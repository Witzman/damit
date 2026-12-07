extends Node
## Work, water and nature. Files in assets/sounds (CC0).

const DIR := "res://assets/sounds/"
## How many recordings of each kind there are.
const TAKES := {"grab": 2, "jerk": 3, "branch": 2, "mud": 2, "leaves": 2, "breakthrough": 1}
## Loudness in dB.
const WORK_DB := -6.0
const CURRENT_DB := -4.0
const CREEK_DB := -20.0
const BIRDS_DB := -16.0

## The kind played last.
var last := ""
var current: AudioStreamPlayer
var creek: AudioStreamPlayer
var birds: AudioStreamPlayer


func _ready() -> void:
	current = _loop("current", -80.0)
	creek = _loop("creek", CREEK_DB)
	birds = _loop("birds", BIRDS_DB)


## Godot reports sounds still playing at quit as leaked resources.
func _exit_tree() -> void:
	for player: AudioStreamPlayer in get_children():
		player.stop()
		player.stream = null
	# let the audio thread let go of them
	OS.delay_msec(120)


## One of the recordings of a kind, a little higher or lower each time.
func play(kind: String) -> void:
	last = kind
	var player := AudioStreamPlayer.new()
	player.stream = load("%s%s_%d.ogg" % [DIR, kind, randi_range(1, TAKES[kind])])
	player.pitch_scale = randf_range(0.9, 1.1)
	player.volume_db = WORK_DB
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


## strength: 0 closed, about 1 broken through.
func set_flow(strength: float) -> void:
	current.volume_db = CURRENT_DB + linear_to_db(clampf(strength, 0.0001, 1.0))


func _loop(name: String, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(DIR + name + ".ogg")
	player.stream.loop = true
	player.volume_db = volume
	add_child(player)
	player.play()
	return player
