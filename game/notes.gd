extends CanvasLayer
## F8 playtest notes: the text, a picture and the game state, one folder per note.

const UiTheme := preload("res://game/ui_theme.gd")

## Tests point this somewhere else.
static var dir := "user://notes"
static var tuning := preload("res://tuning.tres")

## Returns the game state to store with a note.
var state: Callable
var text: TextEdit
var _picture: Image
var _noted := {}
var _mouse := Input.MOUSE_MODE_VISIBLE


func _init() -> void:
	layer = 10
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := PanelContainer.new()
	panel.theme = UiTheme.theme()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var rows := VBoxContainer.new()
	panel.add_child(rows)
	var title := Label.new()
	title.text = "Playtest note - Enter: save, Shift+Enter: new line, Esc: cancel"
	title.theme_type_variation = "Title"
	rows.add_child(title)
	text = TextEdit.new()
	text.custom_minimum_size = Vector2(900, 260)
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.gui_input.connect(_on_key)
	rows.add_child(text)


func open() -> void:
	if visible or not tuning.playtest_notes:
		return
	# picture and state as they are now, before the box covers the view
	_noted = state.call()
	_picture = null
	if DisplayServer.get_name() != "headless":
		_picture = get_viewport().get_texture().get_image()
	_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	text.text = ""
	visible = true
	text.grab_focus()


func save() -> void:
	if not text.text.strip_edges().is_empty():
		var base := dir.path_join(Time.get_datetime_string_from_system().replace(":", "-"))
		var folder := base
		var number := 2
		while DirAccess.dir_exists_absolute(folder):
			folder = "%s_%d" % [base, number]
			number += 1
		DirAccess.make_dir_recursive_absolute(folder)
		var file := FileAccess.open(folder.path_join("note.json"), FileAccess.WRITE)
		if file == null:
			# keep the box open, the text would be lost
			push_warning("Note not saved: %s" % error_string(FileAccess.get_open_error()))
			return
		file.store_string(JSON.stringify(_noted.merged({"text": text.text}), "\t"))
		file.close()
		if _picture != null:
			_picture.save_png(folder.path_join("picture.png"))
	close()


func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = _mouse


func _on_key(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.shift_pressed \
			and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		text.accept_event()
		save()
	elif event.is_action_pressed("ui_cancel"):
		text.accept_event()
		close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("note"):
		if visible:
			close()
		else:
			open()
