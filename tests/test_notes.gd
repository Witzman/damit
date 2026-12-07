extends "res://tests/case.gd"

const Notes := preload("res://game/notes.gd")
const DIR := "user://test_notes"


func _clean() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for folder in DirAccess.get_directories_at(DIR):
		for file in DirAccess.get_files_at(DIR.path_join(folder)):
			DirAccess.remove_absolute(DIR.path_join(folder).path_join(file))
		DirAccess.remove_absolute(DIR.path_join(folder))


func _main() -> Node:
	_clean()
	Notes.dir = DIR
	var main: Node = load("res://game/main.tscn").instantiate()
	tree.root.add_child(main)
	main.new_round(5)
	return main


func _saved() -> Array:
	var notes := []
	for folder in DirAccess.get_directories_at(DIR):
		notes.append(JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(folder).path_join("note.json"))))
	return notes


func test_note_keeps_text_and_state_and_pauses_the_game() -> void:
	var main := _main()
	await main.notes.open()
	check(tree.paused and main.notes.visible, "not open")
	main.notes.text.text = "The log is stuck"
	main.notes.save()
	check(not tree.paused and not main.notes.visible, "still open")
	var notes := _saved()
	check(notes.size() == 1, "notes: %d" % notes.size())
	var note: Dictionary = notes[0]
	check(note.text == "The log is stuck", "text")
	check(note.seed == 5 and note.removed == [] and note.water_level == 1.0, "dam state: %s" % note)
	check(note.position.size() == 3 and note.has("fps") and note.has("look"), "player state: %s" % note)
	main.free()
	_clean()


func test_two_notes_in_one_second_are_both_kept() -> void:
	var main := _main()
	for text: String in ["one", "two"]:
		await main.notes.open()
		main.notes.text.text = text
		main.notes.save()
	check(_saved().size() == 2, "one overwrote the other")
	main.free()
	_clean()


func test_empty_or_closed_note_is_not_saved() -> void:
	var main := _main()
	await main.notes.open()
	main.notes.save()
	await main.notes.open()
	main.notes.text.text = "never mind"
	main.notes.close()
	check(_saved().is_empty() and not tree.paused, "saved or still paused")
	main.free()
	_clean()


func test_notes_can_be_switched_off() -> void:
	var main := _main()
	var tuning: Resource = load("res://tuning.tres")
	tuning.set("playtest_notes", false)
	await main.notes.open()
	check(not main.notes.visible and not tree.paused, "opened although switched off")
	tuning.set("playtest_notes", true)
	main.free()
	_clean()


func test_f8_opens_the_box_and_enter_saves() -> void:
	var main := _main()
	_press(KEY_F8)
	await tree.process_frame
	check(main.notes.visible, "F8 did nothing")
	main.notes.text.text = "typed"
	_press(KEY_ENTER)
	await tree.process_frame
	check(not main.notes.visible and _saved().size() == 1, "Enter did not save")
	main.free()
	_clean()


func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	tree.root.push_input(event)
