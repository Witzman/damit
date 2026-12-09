extends Resource
## The numbers worth playing with. Open res://tuning.tres in the Godot editor and
## change them in the Inspector; hover a name there to read what it does.

@export_group("Water")
## 1.0 is real time; higher runs the whole dam faster (the bot uses it).
@export_range(0.1, 50.0, 0.1) var time_scale := 1.0
## How much faster the pond empties than the plain rule says. The prototype played at 3.
@export_range(0.5, 100.0, 0.5) var pond_speed := 3.0
## Surface of the pond in m2 when nearly empty.
@export_range(10.0, 1000.0, 5.0) var pond_area_low := 80.0
## How much wider it is when full.
@export_range(0.0, 2000.0, 10.0) var pond_area_rise := 340.0
## Water points for draining everything.
@export_range(10, 100000, 10) var water_points := 1000

@export_group("Dam")
## How fast running water wears the mud away.
@export_range(0.0, 1.0, 0.01) var erosion := 0.12

@export_group("Digging")
## Metres of mud the shovel takes per second where it digs deepest.
@export_range(0.05, 3.0, 0.05) var dig_speed := 0.4
## Radius of the shovel in cells (one cell is 10 cm).
@export_range(1.0, 8.0, 0.1) var dig_radius := 2.4

@export_group("Playtest")
## F8 opens a note box. Switch off before a release.
@export var playtest_notes := true
