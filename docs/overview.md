# Code overview

Godot 4, GDScript. `logic/` holds the rules and knows nothing about the screen,
`game/` draws them and reads input. Scenes are built in code; `game/main.tscn`
only starts `game/main.gd`.

## Changing numbers

Open the project in the Godot editor, click `tuning.tres` in the FileSystem dock
and edit the values in the Inspector (water, dam, digging). Save with
Ctrl+S, run with F5. A value you changed has an arrow to reset it.

Not in there yet, so change them in the code:

| What | Where |
|---|---|
| Colours of mud and water, how often they are redrawn | `game/grid_view.gd` and `game/stream.gdshader` |
| Landscape colours, number of trees and rocks | `game/scenery.gd` |
| Model colours | `game/models.gd` |
| Pond and whirl look | `game/water.gdshader`, `game/whirl.gdshader` |
| Sky, fog, sun, camera limits | `game/main.gd` |
| UI colours and text sizes | `game/ui_theme.gd` |
| Texts on screen | `game/hud.gd` |

## Files

| File | What it does |
|---|---|
| `game/main.gd` | Puts the scene together, runs a round, shovel, camera, connects settings to the profile |
| `game/grid_view.gd` | Draws the dam grid and the water over it; finds the cell under the mouse |
| `game/stream.gdshader` | Water running over the dam: foam where it is fast |
| `game/whirl.gdshader` | The pool before the pipe, with a whirl that grows with the flow |
| `game/water.gdshader` | How the pond looks |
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
| `logic/dam_grid.gd` | The dam as a height grid; water flows over it, wears it away, breaks through; points |
| `logic/profile.gd` | Settings on disk |
| `logic/tuning.gd` | The list of values in `tuning.tres` |

F8 in the game saves a note (text, picture, state) under `notes/` in the game's
data folder: `%APPDATA%\Stick by Stick` on Windows, `~/.local/share/Stick by Stick`
on Linux.

`tests/` runs with `godot --headless --path . --script tests/run.gd`,
`tools/screenshot.gd` renders pictures, `tools/bot.gd` plays two rounds with mouse events, `.github/workflows/build.yml` tests and
builds both platforms.
