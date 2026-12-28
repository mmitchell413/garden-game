class_name FittedScroll
extends ScrollContainer
## As tall as what is in it, until the card it belongs to would no longer fit on the screen. Then it scrolls.

const EDGE := 28.0

var content := VBoxContainer.new()
## The card that has to fit on the screen.
var _card: Control


func _init(card: Control, gap := 14) -> void:
	_card = card
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	follow_focus = true
	content.size_flags_horizontal = SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", gap)
	# Room for the outline of a button, which the edge would cut off.
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 4)
	margin.add_child(content)
	add_child(margin)
	margin.minimum_size_changed.connect(func() -> void: fit.call_deferred())
	margin.resized.connect(func() -> void: fit.call_deferred())


func fit() -> void:
	if not is_inside_tree() or not _card.visible:
		return
	var wanted := (get_child(0) as Control).get_combined_minimum_size().y
	var others := _card.get_combined_minimum_size().y - get_combined_minimum_size().y
	var tall := minf(wanted, maxf(120.0, get_viewport_rect().size.y - EDGE * 2.0 - others))
	if not is_equal_approx(custom_minimum_size.y, tall):
		custom_minimum_size.y = tall
	_card.reset_size()
