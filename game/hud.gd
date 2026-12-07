extends CanvasLayer

var points: Label
var hint: Label
var finished: Label
## Settings menu, shown while the mouse is free (start and Esc).
var settings: PanelContainer
var invert: CheckButton


func _init() -> void:
	points = _label(Control.PRESET_TOP_LEFT, 40)
	hint = _label(Control.PRESET_CENTER_BOTTOM, 30)
	hint.offset_top -= 60
	hint.offset_bottom -= 60
	finished = _label(Control.PRESET_CENTER_TOP, 48)
	finished.text = "Road cleared!\nRestart (R)"
	settings = PanelContainer.new()
	settings.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	settings.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(settings)
	var rows := VBoxContainer.new()
	settings.add_child(rows)
	var title := Label.new()
	title.text = "Settings"
	title.add_theme_font_size_override("font_size", 34)
	rows.add_child(title)
	invert = CheckButton.new()
	invert.text = "Invert mouse Y"
	invert.focus_mode = Control.FOCUS_NONE
	invert.add_theme_font_size_override("font_size", 30)
	rows.add_child(invert)
	var crosshair := _label(Control.PRESET_CENTER, 30)
	crosshair.text = "+"
	var help := _label(Control.PRESET_BOTTOM_LEFT, 22)
	help.text = "Click: grab mouse   WASD: move   Hold left button and pull the mouse back   Esc: free mouse   R: restart"


func _label(preset: Control.LayoutPreset, size: int) -> Label:
	var label := Label.new()
	label.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 24)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH if preset in [Control.PRESET_CENTER, Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM] else Control.GROW_DIRECTION_END
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN if preset in [Control.PRESET_CENTER_BOTTOM, Control.PRESET_BOTTOM_LEFT] else Control.GROW_DIRECTION_END
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	add_child(label)
	return label
