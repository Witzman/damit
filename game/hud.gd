extends CanvasLayer

var points: Label
var hint: Label
var finished: Label
## Settings menu, shown while the mouse is free (start and Esc).
var settings: PanelContainer
var invert: CheckButton
var sensitivity: HSlider
var pull_strength: HSlider
var fullscreen: CheckButton
var show_fps: CheckButton
var shadows: CheckButton
var fps: Label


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
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	settings.add_child(margin)
	var rows := VBoxContainer.new()
	rows.custom_minimum_size.x = 380
	margin.add_child(rows)
	var title := Label.new()
	title.text = "Settings"
	title.add_theme_font_size_override("font_size", 34)
	rows.add_child(title)
	invert = _switch(rows, "Invert mouse Y")
	sensitivity = _slider(rows, "Mouse sensitivity", 0.25, 3.0)
	pull_strength = _slider(rows, "Pull strength", 0.5, 2.0)
	fullscreen = _switch(rows, "Fullscreen")
	show_fps = _switch(rows, "Show FPS")
	shadows = _switch(rows, "Shadows")
	fps = _label(Control.PRESET_BOTTOM_RIGHT, 22)
	fps.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	fps.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var crosshair := _label(Control.PRESET_CENTER, 30)
	crosshair.text = "+"
	var help := _label(Control.PRESET_BOTTOM_LEFT, 22)
	help.text = "Click: grab mouse   WASD: move   Hold left button and pull the mouse back   Esc: free mouse   R: restart   F8: note"


func _switch(rows: VBoxContainer, text: String) -> CheckButton:
	var button := CheckButton.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 26)
	rows.add_child(button)
	return button


func _slider(rows: VBoxContainer, text: String, low: float, high: float) -> HSlider:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 26)
	rows.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = 1.0
	slider.focus_mode = Control.FOCUS_NONE
	rows.add_child(slider)
	return slider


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
