# Campaign
An original online battle royale: 16 robots, two maps, and the Front, a wall of burning static that closes in until one is left.

**Maps** (choose in the menu): *The Harbour*, a gritty alien port that differs every match, and *Meridian*, a sunny take on Midtown Manhattan from Central Park to 34th Street, squeezed to match size. Its street plan and building heights come from New York City's open data (`art/midtown/bake.py`); names and shops are invented.

**Play:** double-click `Play Campaign.command`.

**Fresh clone:** download Godot 4.8 from godotengine.org, put `Godot.app` in `.tools/` (not in the repo), then run `.tools/Godot.app/Contents/MacOS/Godot --headless --path . --import` once.

| Action | Gamepad | Keyboard / mouse |
|---|---|---|
| Move / look | Left stick / right stick | WASD / mouse |
| Fire / aim | RT / LT | Left / right button |
| Jump / crouch | A / B | Space / C |
| Climb, vault, go through a window | A facing it (hold A in a jump to grab higher edges) | Space |
| Ladder | Push towards it to climb, away to go down, B slides, A lets go | same with W / S, C, Space |
| Slide | B while sprinting | C while sprinting |
| Reopen the sails | A while falling from high up | Space |
| Pick up gun, get in a car, or reload | X | E, E, R |
| Weapons: back to the last one | Tap Y | Q |
| Weapons: choose one of six | Hold Y, point with the right stick, let go (X drops it) | Hold Tab and point, or 1 to 6 |
| Weapons: next / previous | D-pad right / left | Mouse wheel |
| Repair | D-pad up | H |
| Sprint | Click left stick | Shift |
| Scope zoom | Click right stick | V |
| Throw the chosen canister / smoke | Hold RB / LB to see the arc, release to throw, B puts it away | Hold G / F, C puts it away |
| Next kind of canister | D-pad down | T |
| Driving | RT go, LT brake and reverse, left stick steers, A handbrake, X gets out | W / S, A / D, Space, E |
| Gliding: turn | Left stick | A / D |
| Gliding: dive / float | Right stick down / up | Mouse down / up |
| Pause | Menu | Esc |

Ammunition, repair cells, armour, canisters and attachments are picked up by walking over them; attachments fit themselves to the gun in your hands first.

**Health:** repair cells (+45) and the rarer repair kits (full) stand under a green light and show as green crosses on the map. When you are hurt with none left, a green cross points to the nearest. The kit is used when health is 45 or less, or when there are no cells.

**Canisters:** Frag (23 m throw) · Smoke · Skipper (over 50 m, bursts on contact) · Kettle (10 m, huge blast: throw it and run).

**Beaten robots** leave all their weapons and supplies, at least one repair cell, and a salvage core under a golden light: ammunition for every gun and +25 armour.

**How it moves:** every robot has the same speeds and quick response (`GAIT` in `shared/rules.gd`). *Movement* in the menu, or M while playing, only changes how weighty the body looks: *Balanced* (default), *Heavy* or *Light*. The planted feet and the body dipping onto each step are in `client/stride.gd`. Film them side by side: `Godot --path . res://tests/runlap.tscn -- shots=<dir>`.

**Upper-body movement** (and all of *Light*) comes from human animation clips (`assets/motion/human.res`, baked by `art/motion/bake.gd`), blended by speed; code aims the gun, plants hands and leans the body. Robots are heavy: they take a moment to reach full speed, and a fall from a height drives them into their knees (up to 1.15 s before they can walk) and breaks the ground.

**Meridian's buildings:** about a hundred more can be entered, in four kinds with their own plans (`shared/places.gd`): stores with a stockroom and mezzanine, diners with a kitchen, offices with a stairwell, and atriums with galleries. Townsfolk robots work and shop there; they are unarmed, cannot be hurt and duck when shooting starts. The brands on the shops are spoofs, all in `art/city/signs.py`.

**Cars** can be driven on both maps. They smoke when badly damaged, then explode; the bodywork stops bullets but the driver can be hit through the windows. Bots do not drive.

**Which monitor:** the menu has "Monitor" and "Window: Full screen / Movable". The choice is remembered.

**Vibration:** Off / Light / Normal / Strong in the menu. On macOS, `tools/padbuzz` drives a Stadia pad directly if the system cannot.

**With friends:** choose "Host for friends". Same network: they enter the address shown. Over the internet: forward UDP port 7777 or run a server:
`Godot --headless --path . -- server port=7777 bots=0 map=2` (bots: 0 easy, 1 normal, 2 hard; map: 0 Harbour, 1 Meridian, 2 in turn).

**Layout:** `shared/` rules, movement, map · `server/` match and bots · `client/` prediction, input, robots, HUD · `tests/`.
Numbers to tune (guns) are in `shared/rules.gd`, wall timing in `shared/zone.gd`. The server and every client need the same version.

**Over the internet and other computers:** see `deploy/README.md`.

**Tests**
- Doors, stairs and walkways: `Godot --headless --path . -s res://tests/walk.gd [-- map=1]`
- Windows, ladders, canopies, cargo: `Godot --headless --path . -s res://tests/climb.gd [-- map=1]`
- Running, seen from the side: `Godot --path . res://tests/gait.tscn -- shots=/dir`
- Views of Meridian: `Godot --path . res://tests/city.tscn -- shots=/dir`
- GPU cost per graphics feature: `Godot --path . res://tests/perf.tscn -- quality=2 scale=0.67`
- Weapons, canisters, healing, cars, drops: `Godot --headless --path . --fixed-fps 60 -s res://tests/gear.gd`
- Every car driven wildly: `Godot --headless --path . --fixed-fps 60 -s res://tests/drive.gd [-- map=1]`
- How crowded matches are: `Godot --headless --path . --fixed-fps 60 -s res://tests/crowding.gd [-- map=1]`
- Bot matches: `Godot --headless --path . --fixed-fps 60 -s res://tests/bot_match.gd`
- Autopilot through gamepad events: `Godot --path . -- solo auto [drive] [handy] [fall] secs=60 [lag=100 loss=2] [shots=/dir] [bench]`
- Hostile client: `Godot --headless --path . -- cheat port=N` against a running server

`world/sample.*`, `client/character.gd`, `client/walker.gd` and most of `assets/` belong to the earlier shipwreck graphics study and are not used by the game.

## Look
- The robot (the Longshore) and all guns are generated by `art/blender/longshore.py`. Rebuild the game model with
  `/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python art/blender/longshore.py -- <dir> game`
- Cars: `Blender --background --factory-startup --python art/blender/cars.py -- assets/cars` (add `render` and another folder for pictures)
- Townsfolk: `Godot --path . res://tests/folk.tscn -- shots=<dir> [ply=<dir>]` (`ply` writes the posed robots used in the shop pictures)
- Shop and office interiors behind the windows, and shop signs: `art/city/interiors.py`, `art/city/signs.py`
- Glide, scope and gunshot check: `Godot --path . res://tests/range.tscn -- shots=<dir>`
- The other two bodies: the same command with `art/blender/body.py -- <dir> body=lantern game` or `body=ballast`.
- Pose sheet and hitbox check: `Godot --path . res://tests/poses.tscn -- shots=<dir>`
- Still views of the map: `Godot --path . res://tests/tour.tscn -- shots=<dir> [seed=N] [ring=N] [quality=0-2]`
- The first robots, the violet world and the solid-block harbour are kept in `art/old/`.
