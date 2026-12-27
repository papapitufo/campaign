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
| Reopen the parachute | A while falling from high up | Space |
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

**Falls and climbs:** what the ground suffers and how long the knees take to recover both follow the height of the fall (`Pawn.fell`, `Shots.crater`): dust under a storey, cracks from about 4 m, a wide hole from a tower. Climbing has weight: gather, jump for the edge, hang, heave, get a foot up. Film it: `Godot --path . res://tests/moves.tscn -- shots=<dir> film=1`.

**Buildings of Meridian:** `shared/buildings.gd` (small houses: a shop below, flats above, `_rooms`) and `shared/places.gd` (store, diner, office, atrium, cinema, garage) decide what is solid. `client/fronts.gd` dresses the outsides in nine styles by skin number, `client/homes.gd` the insides, `client/doors.gd` hangs the doors. A shut door is solid: it stops robots, bullets and sight. X (E) opens or shuts the one in front of you, for everybody; bots open them too, and a blast nearby throws them open.

**Upper-body movement** (and all of *Light*) comes from human animation clips (`assets/motion/human.res`, baked by `art/motion/bake.gd`), blended by speed; code aims the gun, plants hands and leans the body. Robots are heavy: they take a moment to reach full speed, and a fall from a height drives them into their knees (up to 1.15 s before they can walk) and breaks the ground.

**Meridian's buildings:** about 250 buildings can be entered, in fifteen kinds with their own plans besides the small houses. `shared/venues.gd` has the bank, firehouse, jazz club, hotel (guest rooms with doors of their own), museum, arcade and three restaurants (pizzeria, noodle house, grand dining room); `client/venues_look.gd` their looks, names and colours, and those that tell offices and atriums apart. `City.SHARE` sets how common each is; no block has two alike. `shared/places.gd` has the rest: stores with a stockroom and mezzanine, diners with a kitchen, offices with a stairwell, and atriums with galleries. `shared/stock.gd` then furnishes every room: it finds free wall and floor, keeps doors, stairs, windows, finds and walking room clear, and places what suits the building (`LISTS`); looks in `client/stock_look.gd`. The brands on the shops are spoofs, all in `art/city/signs.py`.

**Who lives here:** robots run the town, people do the work. Robots shop, commute, dine and sit about (`client/folk.gd`); humans sweep, cook, wait at table, type and push deliveries (`client/person.gd`). A small cast plays whoever is nearest (`Scenery.show_folk`). Nobody of them is armed or can be hurt; they duck when shooting starts. The people are made by `art/blender/humans.py` (MakeHuman, CC0) and move by `art/motion/people.gd`, which fits the animation library to each body and adds the work: sweeping, trays, carts, wiping, typing, cowering. Line-up: `Godot --path . res://tests/people.tscn -- shots=<dir>`.

**Trains:** a subway under 5 Avenue and an elevated line over 2 Avenue, four stops each (59, 50, 42 and 34 ST), two trains a line. Stations are blue and red squares on the map. Walk in while the doors are open, walk about on board, shoot through the windows, land on the roof of the elevated ones. They stop for nobody on the tracks; between the two tracks is safe. `shared/rail.gd` works out where each train is from the match clock alone, so nothing is sent; a robot aboard is carried by the clock of its own input, which keeps prediction exact. Looks: `client/rail_look.gd`; sounds: `art/sound/trains.py`. Test: `Godot --headless --path . --fixed-fps 60 -s res://tests/rail.gd`.

**Cars** can be driven on both maps. They smoke when badly damaged, then explode; the bodywork stops bullets but the driver can be hit through the windows. Bots do not drive.

**Which monitor:** the menu has "Monitor" and "Window: Full screen / Movable". The choice is remembered.

**Vibration:** Off / Light / Normal / Strong in the menu. On macOS, `tools/padbuzz` drives a Stadia pad directly if the system cannot.

**First launch:** on a computer that has never run the game, preparing the graphics takes a minute or two; the game says so, and the match waits (a player counts as ready once their picture moves, `Game.warming`). Keep `shader_baker/enabled` on for the macOS export, and export it with a window (not `--headless`): without it most first launches crashed or hung in Apple's shader compiler; with it 9 of 10 worked, and starting again was enough for the tenth.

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

**Firing:** sounds are built by `art/sound/guns.py` from the dry recordings in `art/sound/dry` (close by, streets away, echo); `client/sounds.gd` mixes them (`_mixer`, `level`), `Game._report` picks what is heard from where. Recoil is a set of springs in `client/avatar.gd` (`fired`, `struck`), its strength from `Avatar.shove`; the player's view jumps and settles where the old recoil would have left it, so gun balance is unchanged. Tests: `tests/recoil.tscn` (strips and measurements), `tests/loud.tscn` (records the mixer's output), `tests/range.tscn -- kick`.
