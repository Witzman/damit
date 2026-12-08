extends Resource
## The numbers worth playing with. Open res://tuning.tres in the Godot editor and
## change them in the Inspector; hover a name there to read what it does.

@export_group("Water")
## How fast the water falls with the dam fully open but not broken (1.0 = all of it in a
## second). A small opening drains at a fifth of this.
@export_range(0.01, 1.0, 0.01) var drain_speed := 0.08
## The same after the breakthrough.
@export_range(0.01, 2.0, 0.01) var breakthrough_speed := 0.35
## Water points for draining everything.
@export_range(10, 100000, 10) var water_points := 1000

@export_group("Dam")
## Share of pieces that are tangled with one higher up.
@export_range(0.0, 1.0, 0.05) var hook_chance := 0.2
## How fast running water frees a piece from its mud (per m3/s and second).
@export_range(0.0, 0.5, 0.005) var wash_rate := 0.03
## Flow over one column (m3/s) that carries loose leaves away.
@export_range(0.05, 2.0, 0.05) var drift_flow := 0.35

@export_group("Pulling")
## Mouse travel in pixels to pull out a free piece.
@export_range(50.0, 3000.0, 10.0) var pull_distance := 600.0
## How many times that a heavy piece needs.
@export_range(1.0, 5.0, 0.1) var heavy_factor := 2.0
## Heavy pieces move in steps of this share of the way.
@export_range(0.05, 0.5, 0.05) var heavy_jerk := 0.25

@export_group("Player")
## Walking speed in metres per second.
@export_range(0.5, 6.0, 0.1) var walk_speed := 2.0

@export_group("Playtest")
## F8 opens a note box. Switch off before a release.
@export var playtest_notes := true
