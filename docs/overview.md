# Code overview

Godot 4, GDScript. `logic/` holds the rules and knows nothing about the screen,
`game/` draws them and reads input. Scenes are built in code; `game/main.tscn`
only starts `game/main.gd`.

## Changing numbers

Open the project in the Godot editor, click `tuning.tres` in the FileSystem dock
and edit the values in the Inspector (water, dam, pulling, walking). Save with
Ctrl+S, run with F5. A value you changed has an arrow to reset it.

Not in there yet, so change them in the code:

| What | Where |
|---|---|
| Piece shapes and colours, highlight, pull and slide animation | top of `game/dam_view.gd` |
| Landscape colours, number of trees and rocks | `game/scenery.gd` |
| Model colours | `game/models.gd` |
| Water heights and colour | `game/water_view.gd` |
| Sky, fog, sun | `game/main.gd` |
| UI colours and text sizes | `game/ui_theme.gd` |
| Texts on screen | `game/hud.gd` |

## Files

| File | What it does |
|---|---|
| `game/main.gd` | Puts the scene together, runs a round, connects settings to the profile |
| `game/player.gd` | First-person camera, walking, mouse look |
| `game/dam_view.gd` | Draws the dam, aiming, pulling, hints |
| `game/water_view.gd` | Water surfaces and flow |
| `game/water.gdshader` | How the water looks |
| `game/effects.gd` | Mud, bubbles and drifting bits; a fixed number of particles |
| `game/scenery.gd` | Road, culvert, banks, rocks, trees |
| `game/terrain.gd` | Shape of the land: creek, banks, embankment, hills |
| `game/terrain.gdshader` | Soil, gravel and grass photos on the land |
| `game/materials.gd` | Photo textures in `assets/ambientcg/` as materials |
| `game/shapes.gd` | Generated meshes: sticks, mud, leaves, pines, grass, rocks |
| `game/models.gd` | Loads and recolours the 3D models in `assets/` |
| `game/hud.gd` | Text on screen and the settings menu |
| `game/ui_theme.gd` | Colours, text sizes and boxes of all UI |
| `game/sounds.gd` | Which sound plays when, and how loud (files in `assets/sounds/`) |
| `game/notes.gd` | F8 playtest notes |
| `logic/dam_generator.gd` | Builds a dam from a seed |
| `logic/dam_model.gd` | Holding forces: which piece is free, heavy, wedged or gone; washing and drifting |
| `logic/pull.gd` | Progress of one pull |
| `logic/water_model.gd` | The pond as a volume running over the crest; points |
| `logic/profile.gd` | Settings on disk |
| `logic/tuning.gd` | The list of values in `tuning.tres` |

F8 in the game saves a note (text, picture, state) under `notes/` in the game's
data folder: `%APPDATA%\Stick by Stick` on Windows, `~/.local/share/Stick by Stick`
on Linux.

`tests/` runs with `godot --headless --path . --script tests/run.gd`,
`tools/screenshot.gd` renders pictures, `tools/bot.gd` plays two rounds with input events, `.github/workflows/build.yml` tests and
builds both platforms.
