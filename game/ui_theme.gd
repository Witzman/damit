extends RefCounted
## The look of every piece of UI: late summer evening, dark wood, cream, amber.

const WOOD := Color(0.13, 0.095, 0.065, 0.88)
const WOOD_LIGHT := Color(0.3, 0.22, 0.15)
const CREAM := Color(0.97, 0.92, 0.82)
const AMBER := Color(0.95, 0.64, 0.26)

static var _theme: Theme


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font_size = 26
	for type: String in ["Label", "CheckButton", "TextEdit"]:
		_theme.set_color("font_color", type, CREAM)
	for state: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		_theme.set_color(state, "CheckButton", AMBER)
	_theme.set_color("button_checked_color", "CheckButton", AMBER)
	_theme.set_color("button_unchecked_color", "CheckButton", CREAM.darkened(0.35))
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		_theme.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())

	_theme.set_stylebox("panel", "PanelContainer", _box(WOOD, 20, AMBER.darkened(0.35)))
	_theme.set_stylebox("normal", "TextEdit", _box(WOOD_LIGHT.darkened(0.4), 12, WOOD_LIGHT))
	_theme.set_stylebox("focus", "TextEdit", _box(Color.TRANSPARENT, 12, AMBER))
	_theme.set_color("caret_color", "TextEdit", AMBER)
	_theme.set_stylebox("slider", "HSlider", _box(WOOD_LIGHT, 4))
	_theme.set_stylebox("grabber_area", "HSlider", _box(AMBER.darkened(0.2), 4))
	_theme.set_stylebox("grabber_area_highlight", "HSlider", _box(AMBER, 4))

	# variations: Chip is a small plate on the HUD, Title a heading, Banner the big news
	_variation("Title", 34, AMBER)
	_variation("Chip", 30, CREAM)
	_theme.set_stylebox("normal", "Chip", _box(WOOD, 12))
	_variation("Small", 20, CREAM)
	_theme.set_stylebox("normal", "Small", _box(WOOD, 8))
	_variation("Banner", 48, AMBER)
	_theme.set_stylebox("normal", "Banner", _box(WOOD, 18, AMBER))
	_variation("Crosshair", 30, CREAM)
	_theme.set_color("font_outline_color", "Crosshair", Color.BLACK)
	_theme.set_constant("outline_size", "Crosshair", 8)
	return _theme


static func _variation(name: String, size: int, color: Color) -> void:
	_theme.set_type_variation(name, "Label")
	_theme.set_font_size("font_size", name, size)
	_theme.set_color("font_color", name, color)


static func _box(color: Color, padding: int, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(8)
	box.set_content_margin_all(padding)
	if border.a > 0.0:
		box.border_color = border
		box.set_border_width_all(2)
	return box
