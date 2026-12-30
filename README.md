# Campaign
An original online battle royale: 16 robots, two maps, and the Front, a wall of burning static that closes in until one is left. Made with [Godot 4.8](https://godotengine.org). It is a work in progress.

![Looking out over Meridian from a tower](docs/shot1.jpg)

| | |
|---|---|
| ![Running past the cherry trees](docs/shot2.jpg) | ![The bridge in the park](docs/shot3.jpg) |
| ![A street in Meridian](docs/shot4.jpg) | ![Through the scope](docs/shot5.jpg) |

**Jump to:** [Play it](#play-it) · [Play with others](#play-with-others) · [Controls](#controls) · [How the video was made](#how-the-video-was-made) · [How the game works](#how-the-game-works) · [License](#license)

**The maps:** *The Harbour*, a gritty alien port that differs every match, and *Meridian*, a sunny take on Midtown Manhattan from Central Park to 34th Street, squeezed to match size. Its street plan and building heights come from New York City's open data (`art/midtown/bake.py`); names and shops are invented.

## Play it
**[Download the game](https://github.com/papapitufo/campaign/releases/latest)** for Mac (Apple silicon, macOS 14 or later) or Windows (64-bit). Unpack it, open Campaign, choose *Play against bots*.

It is not signed with a paid developer account, so the computer warns you the first time:
- **Mac:** open it once and choose *Done*, then *System Settings → Privacy & Security → Open Anyway*.
- **Windows:** *More info*, then *Run anyway*.

The first match takes a few minutes to prepare; after that it is quick. A gamepad is best, keyboard and mouse work too. If it runs slowly, set *Settings → Graphics* to *Fast*. It is built and tested on a Mac mini M4; the Windows version has not been tried on a real PC yet, so please open an issue with how it goes.

### Run it from the source
1. Download **Godot 4.8**, the standard version, from [godotengine.org](https://godotengine.org/download). On a Mac, put it in Applications.
2. Get the project (several hundred MB): `git clone --depth 1 https://github.com/papapitufo/campaign.git`
3. Start it:
   - **Mac:** double-click `Play Campaign.command`.
   - **Windows:** open Godot, choose *Import*, pick `project.godot` in the folder, wait until the files are imported, then press F5.
4. Choose *Play against bots*.

The first start takes several minutes, because the files are imported.

## Play with others
Up to 16 players, everyone for themselves; bots fill the empty places. **Everybody needs the same version**: the same download, or the same state of the source. Mac and Windows are meant to play together.

One person hosts by choosing **Host for friends**. The others type the host's address in the menu and choose **Join friend**. Those who arrive in the first 45 seconds restart the match with everybody in it; later ones watch until the next. When the host leaves, the match ends.

| Where your friends are | What address they type | What the host does |
|---|---|---|
| **Same home or network** | The one the game shows the host, such as 192.168.1.20 | Allow incoming connections if the computer asks |
| **Somewhere else, the simple way** | The host's [Tailscale](https://tailscale.com) address, which starts with 100. | Everybody installs Tailscale and joins the same private network, or the host shares their computer with them. Nothing is opened to the internet |
| **Somewhere else, without extra programs** | The host's public address | Forward **UDP port 7777** to the host's computer in the router |
| **A server that is always on** | The server's address | Follow [`deploy/README.md`](deploy/README.md), which also explains how to build apps to hand out |

So far this has been tested with two copies of the game on one Mac, joining through its network address, and with simulated lag. It has not been tried between separate homes yet; please open an issue with what you find.

**Good to know before you open it to the internet:** there is no password and traffic is not encrypted, so anyone who has the address can join. Share it only with people you trust, and close the port when you are done. The server decides everything that happens and checks what players send, but it has not been hardened against attacks.

A server without a window, on any computer: `Godot --headless --path . -- server port=7777 bots=0 map=2` (bots: 0 easy, 1 normal, 2 hard; map: 0 Harbour, 1 Meridian, 2 in turn).

## Controls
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
| Look around without turning | Click the right stick (again to stop), or hold it in | Hold Alt |
| Fire the rockets, or throw the chosen canister | Hold RB to see the arc, release, B puts it away | Hold G (F for smoke), C puts it away |
| Shield | Hold LB | Hold Ctrl or the side mouse button |
| Next: rockets or another kind of canister | D-pad down | T |
| Driving | RT go, LT brake and reverse, left stick steers, A handbrake, X gets out | W / S, A / D, Space, E |
| Gliding: turn | Left stick | A / D |
| Gliding: dive / float | Right stick down / up | Mouse down / up |
| Pause | Menu | Esc |

Ammunition, repair cells, armour, canisters and attachments are picked up by walking over them; attachments fit themselves to the gun in your hands first.

## How the video was made
Every picture comes out of the real game; nothing is drawn or generated afterwards except the titles. The scenes are staged: scripts hold the controls instead of a person.

1. **One clock.** [`tests/film.gd`](tests/film.gd) runs the server and one player inside the same program, on a clock that only moves when a picture is finished. A slow picture takes longer to make but never stutters.
2. **Actors.** `Hands` presses the player's buttons, `Actor` plays the opponents. The robots still move, shoot and get hit by the game's own rules.
3. **Cameras.** Some shots are the player's own view, others a free camera on a path. Each scene is a short function at the end of the file.
4. **Filming.** Godot's movie mode writes 60 pictures a second with sound at 2560x1440. The game prints which pictures are worth keeping.
5. **Cutting.** [`tools/film/edit.py`](tools/film/edit.py) has `ffmpeg` cut the scenes to the exact picture, balance the sound scene by scene and lay the titles over it: 3600 pictures, 60 seconds.

Make it yourself, on a Mac (needs `ffmpeg`, and Python with Pillow): `tools/film/make.sh trailer.mp4 1080`

The game and the filming scripts were written together with [Claude Code](https://claude.com/claude-code).

## How the game works
**Health:** repair cells (+45) and the rarer repair kits (full) stand under a green light and show as green crosses on the map. When you are hurt with none left, a green cross points to the nearest. The kit is used when health is 45 or less, or when there are no cells.

**Canisters:** Frag (23 m throw) · Smoke · Skipper (over 50 m, bursts on contact) · Kettle (10 m, huge blast: throw it and run).

**Rockets and shield:** every robot starts with one salvo of *Hornets*, four small rockets that rise out of the backpack and follow the same kind of arc as a throw, up to about 120 m; more lie about, three salvos at most. The shield is folded on the left forearm: it stops bullets and blasts from the front (180 damage, then it breaks and is gone for 10 seconds; a scratched one mends after 4 seconds of peace). Behind it a robot walks slowly and cannot shoot, reload or repair. Numbers: `SALVO` and `SHIELD` in `shared/rules.gd`; looks: `Avatar._gadgetry`.

**Being hit:** a round leaves sparks, flakes of paint and a glowing dent where it lands on the plating, and nudges the robot by where it struck: chest, arm, head or leg (`Avatar.struck`, `Shots._meet`). Only for the eye; feet and aim are untouched. Stills and measurements: `Godot --path . res://tests/arms.tscn -- shots=<dir>`.

**Beaten robots** leave all their weapons and supplies, at least one repair cell, and a salvage core under a golden light: ammunition for every gun and +25 armour.

**Special deliveries:** three times a match (1:10, 3:25 and 5:30) a doorbell rings and a cargo drone drops a crate inside the next circle: a gun with everything on it, repairs, and the golden plating (armour to 150, and everybody sees you shine). A gold diamond marks it on the map, the compass and in the street. Do not stand underneath. When and where follow from the seed (`shared/parcels.gd`), so nothing is sent; looks in `client/parcel_look.gd`. Stills: `Godot --path . res://tests/parcel.tscn -- shots=<dir>`.

**Match length:** ten minutes at most, in six stages (`shared/zone.gd`); against bots it is usually over in five to nine. Bots loot first and pick fights from further off as the match goes on; one that gets nowhere indoors feels its way to a door (`Bot._way_out`).

**Your record and paints:** matches, wins, robots beaten and damage are kept on this computer (`user://record.cfg`, `client/record.gd`) and earn eight paints beyond the six free ones (`Avatar.PAINTS`). Looks only. Leaving a match early does not count, nor does the autopilot. Test: `Godot --headless --path . -s res://tests/record.gd`.

**How it moves:** every robot has the same speeds and quick response (`GAIT` in `shared/rules.gd`). *Movement* in the menu, or M while playing, only changes how weighty the body looks: *Balanced* (default), *Heavy* or *Light*. The planted feet and the body dipping onto each step are in `client/stride.gd`. Film them side by side: `Godot --path . res://tests/runlap.tscn -- shots=<dir>`.

**Falls and climbs:** what the ground suffers and how long the knees take to recover both follow the height of the fall (`Pawn.fell`, `Shots.crater`): dust under a storey, cracks from about 4 m, a wide crater from a tower. The crater (`client/crater.gd`) is geometry, not a picture: slabs drawn with the ground's own material (`Scenery.surface`) heaved up round crushed gravel whose floor stays level, because feet and the server know nothing of it. It is only for the eye, stays for the match (24 at most) and stops at walls and edges. Stills: `Godot --path . res://tests/crater.tscn -- shots=<dir> map=1`; live: `auto solo handy fall map=1`. Climbing has weight: gather, jump for the edge, hang, heave, get a foot up. Film it: `Godot --path . res://tests/moves.tscn -- shots=<dir> film=1`.

**Buildings of Meridian:** `shared/buildings.gd` (small houses: a shop below, flats above, `_rooms`) and `shared/places.gd` (store, diner, office, atrium, cinema, garage) decide what is solid. `client/fronts.gd` dresses the outsides in nine styles by skin number, `client/homes.gd` the insides, `client/doors.gd` hangs the doors. A shut door is solid: it stops robots, bullets and sight. X (E) opens or shuts the one in front of you, for everybody; bots open them too, and a blast nearby throws them open.

**Upper-body movement** (and all of *Light*) comes from human animation clips (`assets/motion/human.res`, baked by `art/motion/bake.gd`), blended by speed; code aims the gun, plants hands and leans the body. Robots are heavy: they take a moment to reach full speed, and a fall from a height drives them into their knees (up to 1.15 s before they can walk) and breaks the ground.

**Meridian's buildings:** about 250 buildings can be entered, in fifteen kinds with their own plans besides the small houses. `shared/venues.gd` has the bank, firehouse, jazz club, hotel (guest rooms with doors of their own), museum, arcade and three restaurants (pizzeria, noodle house, grand dining room); `client/venues_look.gd` their looks, names and colours, and those that tell offices and atriums apart. `City.SHARE` sets how common each is; no block has two alike. `shared/places.gd` has the rest: stores with a stockroom and mezzanine, diners with a kitchen, offices with a stairwell, and atriums with galleries. `shared/stock.gd` then furnishes every room: it finds free wall and floor, keeps doors, stairs, windows, finds and walking room clear, and places what suits the building (`LISTS`); looks in `client/stock_look.gd`. The brands on the shops are spoofs, all in `art/city/signs.py`.

**Who lives here:** robots run the town, people do the work. Robots shop, commute, dine and sit about (`client/folk.gd`); humans sweep, cook, wait at table, type and push deliveries (`client/person.gd`). A small cast plays whoever is nearest (`Scenery.show_folk`). Nobody of them is armed or can be hurt; they duck when shooting starts. The people are made by `art/blender/humans.py` (MakeHuman, CC0) and move by `art/motion/people.gd`, which fits the animation library to each body and adds the work: sweeping, trays, carts, wiping, typing, cowering. Line-up: `Godot --path . res://tests/people.tscn -- shots=<dir>`.

**The people one by one:** 22 of them, each with a face, build, clothes and work of their own (`WHO` at the top of `art/blender/humans.py`; who does what: `client/person.gd`). Out on the street there is a musician with listeners, dog walkers with robot dogs, couriers, builders at the roadworks and a gardener (`City._life`). Rebuilding them needs the MakeHuman system assets and community clothing packs unpacked somewhere: `Blender -b --python art/blender/humans.py -- <system assets> <packs> <out>`. Some clothes are CC BY: whoever adds one has to add it to `ASSETS.md` and `assets/credits.txt`, which the menu shows under Settings, Credits.

**Trees and plants:** `City` decides where trees and big bushes stand (`greens`, `bushes`), so they are the same for everybody: trunks are solid, and bots lose sight of a robot crouched in a bush from more than 7 m. `client/plants.gd` draws them and adds flower beds, window boxes, ivy and grass, which are only for the eye. Trees are grown by `art/plants/grow.gd` with leaves from `art/plants/twigs.py`; the small plants come through `art/plants/ground.py`.

**Wear and tear:** `client/grit.gd` puts adverts, sprayed names and bills on blank walls, bricks up old windows, adds pipes, rubbish and litter. The bigger things on the pavement are solid (`City._clutter`). Cracks, patches, oil, covers and puddles are in `world/shaders/city_ground.gdshader`. The pictures come from `art/city/grit.py`.

**Light in Meridian:** on Balanced and Beautiful, light bounces between walls, street and shop windows (Godot's SDFGI, set up in `CityLook.light`), plus two faint lights without shadows so shade stays playable. It costs about 1 ms a frame on an M4; Fast leaves it out, and `nogi` on the command line switches it off to compare. Anything that moves has to go through `Scenery.loose`, or it leaves its glow behind.

**Trains:** a subway under 5 Avenue and an elevated line over 2 Avenue, four stops each (59, 50, 42 and 34 ST), two trains a line. Stations are blue and red squares on the map. Walk in while the doors are open, walk about on board, shoot through the windows, land on the roof of the elevated ones. They stop for nobody on the tracks; between the two tracks is safe. `shared/rail.gd` works out where each train is from the match clock alone, so nothing is sent; a robot aboard is carried by the clock of its own input, which keeps prediction exact. Looks: `client/rail_look.gd`; sounds: `art/sound/trains.py`. Test: `Godot --headless --path . --fixed-fps 60 -s res://tests/rail.gd`.

**Cars** can be driven on both maps, the box truck too. They smoke when badly damaged, then explode; the bodywork stops bullets but the driver can be hit through the windows. Bots do not drive.

**Which monitor:** the menu has "Monitor" and "Window: Full screen / Movable". The choice is remembered.

**Vibration:** Off / Light / Normal / Strong in the menu. On macOS, `tools/padbuzz` drives a Stadia pad directly if the system cannot.

**First launch:** on a computer that has never run the game, preparing the graphics takes a minute or two; the game says so, and the match waits (a player counts as ready once their picture moves, `Game.warming`). Keep `shader_baker/enabled` on for the macOS export, and export it with a window (not `--headless`): without it most first launches crashed or hung in Apple's shader compiler; with it 9 of 10 worked, and starting again was enough for the tenth. Since the new plants and cars it also needs `min_macos_version_arm64` at 14.0 or later: at 13.0 the main shaders cannot be prepared in advance and a first launch crashed; at 14.0 six of six worked, in about two minutes each.

**Layout:** `shared/` rules, movement, map · `server/` match and bots · `client/` prediction, input, robots, HUD · `tests/`.
Numbers to tune (guns) are in `shared/rules.gd`, wall timing in `shared/zone.gd`. The server and every client need the same version.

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
- Any spot in Meridian: `Godot --path . res://tests/city.tscn -- shots=/dir "eye=x,y,z,tx,ty,tz;..."`
- Film scenes for a trailer (smooth on any machine, scenes are the functions at the end of the script): `Godot --path . --write-movie out.avi --fixed-fps 60 res://tests/film.tscn -- take=jump`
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

## License
The code is under the [MIT license](LICENSE): use it, change it, share it, and keep the notice.

**Not everything in this repository is MIT.** The models, textures, sounds and fonts made by others keep their own licenses, listed one by one in [`ASSETS.md`](ASSETS.md). Most are CC0. Some clothes and hair of the townspeople are **CC BY**: if you pass them on, name their makers (`assets/credits.txt` is ready to use). The Barlow Condensed font is under the SIL Open Font License, and the Terrain3D add-on is MIT with its own notice.

Shop names in Meridian are parodies. Campaign is not connected with, or endorsed by, any real brand, or by the City of New York.

Made by [Robi Moller](https://www.robimoller.com).
