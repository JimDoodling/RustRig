# RustRig

*Build it from scrap. Drive it till it breaks. Weld it back together.*

Build a rig from wrecks and rust, then drive it east down an endless procedural wasteland road. Salvage parts, mine and
research, bolt on guns, winches and drills, and fight raiders through storms, swamps and snow. Every bolt is
physics-driven, so what you build is how it drives, how it crashes, and how it survives.

Side-scrolling vehicle construction, mining and industry game, in an infinite procedural open world. This is the production codebase: **Godot 4.4** for rendering, UI and gameplay scripts, plus a **C++ GDExtension sim core** that owns a **Box2D v3** physics world, as set out in the design document.

## Getting started, contributing and licence

- **Set up (Windows):** `powershell -ExecutionPolicy Bypass -File .\setup_windows.ps1` downloads the Godot 4.4.1
  editor into `tools/` (it's too big for GitHub), imports the assets and starts the game.
- **Editors:** `play_windows.bat editor` opens the Godot editor; `asset_studio.bat` (or `AssetStudio.exe`) opens
  RustRig's own Asset Studio for browsing and editing the art.
- **Helping out:** see [CONTRIBUTING.md](CONTRIBUTING.md) for building, tests and pull requests.
- **Licence:** the code is open source under the [MIT licence](LICENSE). The art, audio, music, game data and the
  RustRig name are all rights reserved ([ASSETS-LICENSE.md](ASSETS-LICENSE.md)): RustRig will be sold on Steam.

## Playing

Build a rig from scrap and drive it east along the Ironroad, which never ends: the land is generated as you go. You
can always go back: the **TURN** button (or /) turns the rig round to face west, and it drives there in its forward
gears. Wrecks and trees you passed are still there when you return, though raiders pick over the old ground. The **Road Log** (the goal line under the map strip) leads the way. Its opening
chain of 20 goals teaches the game: drive, salvage, mine, build a workbench, research, add parts, beat raiders and
outposts, float on a lake, send out a drone, and push on to the old rail terminus at 20 km. Each goal pays materials into
cargo and shows a hint as it opens. Past the terminus the end-game goals open (a mobile base, trading, beasts,
fortresses, a raider Titan), a marker every 5 km pays out, and the road, its raiders and its beasts keep getting
harder for as far as you can drive. A signpost stands every kilometre.

**The map.** The strip at the top shows what you can see now, the land band along its foot, your pins, the next land
and how far your diesel will take you. **Tab** opens the road log: a zoomable side-on map of the whole road so far.
It remembers every trading post, camp, city, raider camp, wreck, lake and landmark you have seen. Click it to drop a
pin, and right-click a pin to lift it. Traders sell survey charts (30 scrap) that show the next 3 km before you drive
them, and some wrecks hold one. Every new kilometre east pays a small milestone bag, and every fifth pays a bigger one.
Every few km **the road forks**. The old highway is graded flat and easy on fuel, but a raider band works it. The back
trail is rough country, with a salvage cache where the roads meet again.

The game starts on a title screen (Continue, New game, Settings, Controls, Quit). It saves on quit, autosaves while
you drive, and loads your last save when it starts. Esc pauses and opens Settings, which covers window, frame cap,
detail, time of day, camera and the master, effects and music volume.

| Keys | Action |
| --- | --- |
| A / D | drive (throttle and reverse) |
| Space | brake |
| W / S | tilt the rig (flaps on wings, pitch with rotors) |
| Shift | thrusters |
| V | rotors |
| 1-4 | piston and joint channels |
| T, or middle mouse | fire or release the winch at the cursor |
| G | next winch |
| F | drill arm |
| L | latch a load with a hook, claw or magnet, or dock a parked section with a docking clamp |
| X | lay or fold a deployable bridge |
| M | lay a mine |
| Y | smoke |
| I | lights |
| Page Down / Page Up | flood or blow ballast tanks (dive and surface) |
| End | drop or raise anchors and outriggers |
| Delete | fire decouplers (the section stays parked where it falls) |
| Backspace | recover the rig upright |
| Home | tow the rig back to camp |
| E | get out, or board the rig |
| on foot: A / D, W / Space, hold Space in the air | walk, jump, jetpack |
| on foot: left mouse, right mouse | dig, place dirt |
| on foot: hold F | salvage a wreck or chop a tree |
| on foot: 1 / 2, G | pickaxe or rifle, throw a charge |
| B | build mode: wheel or 1-0 picks a part, R rotates, TAB changes category, G builds on the ground (camp) |
| K | production |
| U | research |
| C | workshop |
| O | logic (ENTER edits a controller's IronScript) |
| J | dump cargo |
| Q | launch or recall the drone (a drone brain flies it by itself) |
| Z | command mode |
| F5 / F9 | save / load |
| P | pause |
| H | help |
| F12 | developer tools (switch them on in Settings first) |

Every action above can be rebound: Esc, then Settings, then Key bindings. A gamepad works as well. The left stick drives
and tilts, and the buttons map as follows:

| Button | Action |
| --- | --- |
| A | brake |
| B | get out |
| X | winch |
| Y | build |
| LB | drone |
| RB | thrusters |
| d-pad | drill, recover, latch, bridge |
| Back | help |
| Start | menu |

Menus take the d-pad or stick, with A to choose and B to go back.

**The road** gets harder and richer as it goes:
- Wrecks carry more, plus their biome's own materials, and better parts past 5 km.
- Outposts come as fortresses and supply depots.
- Fast hunter drones join past 8 km.
- Armoured raider **warlords** guard 5, 10 and 15 km and the approach to the terminus.
- Deserts raise sandstorms that spoil enemy aim, mountains drop rockfalls, and volcanic ground has hot vents.

**Raiders and abandoned rigs.** Raider buggies drive straight past the rig without touching it: they ram and shoot,
but the two never collide. A beaten raider either explodes into a wreck, sits and burns, or is abandoned by its crew.
Further up the road you also come across rigs that were left behind, either intact or burnt out.
- **Abandoned:** walk up on foot and press E to take it over. You drive it away, and you can keep it and build on it.
  Your old rig stays parked where it was; walk back to it and press E to swap back. Your cargo goes with you, not with
  the rig. Loot in its boot goes into your parts inventory.
- **Burning:** too hot to touch for about 25 s, then it is burnt out.
- **Burnt out:** nothing left to drive. Some parts are gone, and the rest are badly damaged.
- Hold F beside any of them to strip it, one part at a time, starting with the boot. Strip too much and it won't drive.

**The loot table** is a set of spreadsheets in `project/data/loot/`. Open them in Excel and save them as CSV:
- `tiers.csv`: when each tier of part starts to drop (`from_km`) and how common it is (`weight`).
- `sources.csv`: one row per kind of find (field wreck, raider, outpost, cache, warlord, abandoned rig). Each row
  sets the chance it holds a part and the chance of a better one. The raider row sets how often a beaten raider
  explodes, burns or is abandoned. The derelict row sets how often abandoned rigs appear, and how many are burnt out.
- `parts.csv`: every part that can drop. Each part has a tier, a `weight_x` multiplier (0 means it never drops), an
  optional `from_km` of its own, and the sources it may come from (blank means any; separate several with `;`).
After editing, run `tests/_loot_report.gd` to write `report_by_km.csv`. It lists each tier's share and the most
likely drops at 0 to 22 km. `tests/_loot_csv.gd` adds new catalog parts to `parts.csv` and keeps your edits.

**After the terminus** the road goes on: a marker every 5 km pays out, and warlords keep coming, each tougher than the
last. Or start **New Game+** from the menu. It gives a new world, keeps your research and your rig, and makes enemies
tougher by half per level.

Getting stuck is part of the road. Back up and take a run at an obstacle, winch up it, dig a ramp on foot, or press
Backspace. The game reminds you when the rig sits under throttle and goes nowhere.

## Layout

| Path | What |
| --- | --- |
| `extension/src/terrain.*` | Procedural destructible terrain: density chunks (32×320 cells, 0.25 m), marching-squares collision and render meshes, terrain zones (plains, rolling, rock garden, badlands), caves, ores, boulders, digging, fog of the underground |
| `extension/src/iron_sim.*` | `IronSim` node exposed to Godot: owns the Box2D v3 world, runs a fixed 120 Hz step, builds vehicles from part lists (merged chassis body + sprung, motorised wheel joints), load-scaled suspension, gear boost, wheelie control, air levelling, jack stands |
| `extension/SConstruct` | Builds Box2D (C17, -O2) + sim core against godot-cpp into `project/bin/` |
| `project/` | Godot project: `scenes/main.tscn`; `scripts/main.gd` (input, camera, terrain meshes, build mode, drones, bridges, ballast, welder); `vehicle_view.gd` (rig art, legs, beams); `hud.gd`; `sky_view.gd`; `parts.gd` (catalog to behaviour); `road_log.gd` (goals); `landmarks.gd` (km posts, terminus); `water_view.gd`; `sfx.gd` (sampled engine and synthesized effects); `esc_menu.gd` (title and pause menus) |
| `thirdparty/` | `godot-cpp` (tag godot-4.4-stable), `box2d` (v3, MIT) |

## Windows

The Windows sim core DLL is prebuilt in `project/bin/`, so you only need Godot to play.

1. In PowerShell, from this folder: `powershell -ExecutionPolicy Bypass -File .\setup_windows.ps1`. It downloads Godot 4.4.1 into `tools\`, checks the checksum, imports the project and starts the game.
2. Afterwards, `play_windows.bat` runs the game and `play_windows.bat editor` opens the Godot editor.
3. To change the C++ sim core: `setup_windows.ps1 -Dev` installs Python, SCons and the Visual Studio C++ build tools (via winget) and rebuilds; `build_windows.bat` rebuilds after that.

### Standalone exe

`export\RustRig.exe` is the exported release build. Its game data is in `RustRig.pck` beside it, not packed into the exe (a large exe with data appended tripped Norton's heuristic scan), and it needs `libironroad.windows.template_release.x86_64.dll` next to it; copy the three together. `RustRig.lnk` starts it and can be pinned to the taskbar. To export again after changes:

1. `build_windows.bat release` (release sim core DLL).
2. `tools\Godot_v4.4.1-stable_win64_console.exe --headless --path project --export-release "Windows Desktop" ../export/RustRig.exe`

The preset (`project/export_presets.cfg`) uses the official 4.4.1 Windows templates in `tools\export_templates\`. Godot sets an exe icon with `rcedit`, which is not installed, so the preset exports from `windows_release_x86_64_ironroad.exe`, a template copy that already carries `project/icon.ico` (made with `tools\set_exe_icon.ps1`; rerun that on a fresh copy of the template if the icon changes). The autotest checks values at fixed frame numbers, so compare runs with `--fixed-fps 60`; without it, results vary with machine speed.

## Build and run (Linux)

```bash
./build.sh            # debug GDExtension -> project/bin/libironroad.linux.template_debug.x86_64.so
./build.sh release    # optimised build
```

Open `project/` in Godot 4.4 (or run `godot4 --path project`).

**Controls:**

- Drive: A/D, Space brake, W/S tilt.
- Dig: hold left mouse button near the rig.
- Drone: Q launches/recalls it (needs a drone bay). WASD fly, left mouse mines, right mouse repairs the rig part nearest the cursor (uses iron). It docks to unload and recharge.
- Economy: J opens the dump menu (number = 5, Shift+number = all; dumped cargo is left as a pile you can pick up). On foot, hold F at a wreck to salvage. Smelters turn ore into plates, coal tops up fuel automatically.
- Actuators: Shift fires thrusters, V toggles rotors (W/S then steer the pitch), 1–4 toggle pistons, T or middle mouse fires/releases the selected winch at the cursor (G cycles winches), Backspace rights the rig.
- On foot: E leaves or boards the rig (within 3.5 m). A/D walk, W or Space jumps, hold Space in the air for the jetpack. Left mouse digs, right mouse places dirt.
- Build mode: B. Pick a part with 1–0 or the mouse wheel, R rotates, left mouse places, right mouse removes. The rig is held on jack stands while building and lifted clear of the ground before it is set down.

Headless tests (`run_tests.sh` runs them all, plus a 2-minute soak and these checks in `tests/`):
`watercheck`, `walkercheck`, `kitcheck`, `goalcheck`, `contentcheck`, `keycheck`, `savecheck` (a big rig round trip,
old and damaged saves) and `fuzzcheck` (random rigs never blow up). `RustRig.exe -- --bench [--uncapped]`
benchmarks a 70-part rig against 22 enemies. the gameplay autotest, `tests/progcheck.gd` (era 1-2 progression) and `--playtest` (the opening through real key and mouse input). The autotest: drives, digs, walks and jetpacks, drops the rig 9 m for crash damage, then exercises pistons, winch, drone, repair, smelting, dump/salvage, combat, bands, ridges, hidden caverns, ground radar, workshop, allies, command mode, charges, drill arm, ladder, crusher, solar and a save/load round trip. Add `--trace` after `--autotest` for per-frame diagnostics.

```bash
GODOT=/path/to/Godot_v4.4.1-stable_linux.x86_64 ./run_tests.sh
```

## Content: the catalog drives the game

`project/data/` holds the content database generated by `rig-design/content/generate.py`: 999 parts, 1140 recipes, 31 raw materials and 147 research nodes. Scripts load it through `Catalog` (`scripts/catalog.gd`). The catalog is authoritative. Its real-world numbers reach the game through one scaling layer in `scripts/parts.gd` and `scripts/catalog.gd`, so balance is tuned in one place:

| Constant | Value | Meaning |
| --- | --- | --- |
| `Catalog.DEPTH_SCALE` | 0.08 | catalog depth (m) -> world depth (the world is ~60 m deep) |
| `Parts.HP_SCALE` | 0.12 | catalog HP -> game HP (wheels x4) |
| `Parts.TORQUE_SCALE` | 3.0 | engine torque -> wheel drive torque |
| `Parts.GRIP_SCALE` | 2.6 | `grip_dirt` -> tyre friction |
| `Parts.RANGE_SCALE` / `DMG_SCALE` | 0.055 / 0.075 | weapon range and damage -> screen scale |

**World:** Earth's resources come from `materials.json`: one generation rule per "found" entry, with its biome, its depth range (scaled) and its abundance. The catalog's hardness decides which tool can dig what; hand tools dig up to hardness 2. Biomes map onto the terrain zones: plains are grassland or jungle, rolling hills are forest or tundra, rock garden is mountains or volcanic, badlands are desert or salt flats. Wreck fields overlay all of them. Rock yields `stone`. Trees in forest and jungle give wood and latex sap.

**Attachment:** neighbouring parts join only where both facing sides (the catalog's N/E/S/W types, rotated with the part) take a joint. Exhausts and drill tips need the cell in front of them clear. Wheels and tracks hang under a part (axle).

**Fluids:** pumps (camp only) draw water anywhere, crude oil in desert and brine on salt flats, at the catalog rate x0.1, into fluid tanks (1 item = 1 litre).

**Parts:** every catalog subfamily maps to a behaviour (`Parts.ROLE`). These include structure, cockpit, wheel, engine, battery, fuel tank, machine, lab, storage, winch, piston, drill, radar, ground radar, weapon and drone dock. Parts occupy their real footprint (for example a 2x2 smelter or a 3x3 wheel), and mass and HP come from the catalog. **Joints:** hinges, rotators, ropes, chains, springs and tow hitches split the rig into bodies. Walking out from the cockpit, everything beyond a joint part rides on its own child body: a hinge is a servo within the catalog range (on = 75% of its upper limit), a rotator a motor at `max_rpm`, a rope or chain hangs slack up to its length, a spring uses its stiffness, and a tow hitch (coupler) is a free pivot within +-70 degrees, so whatever is built beyond it, on its own wheels, is a trailer. Pistons and hinges or rotators share actuator channels 1-4 in build order. Booms are structural. **Loads:** wrecks and dumped piles within 22 m of the rig are physics bodies (60 kg + 12 kg per unit of salvage + 80 kg per intact part). L latches the nearest load in reach of a crane hook, claw or magnet (within its catalog rated load and range; magnets hold metal only) or lets go, and the winch cable (T) hooks a load as well as the ground, so you can tow or crane salvage back to camp. **Flight:** wings make lift and drag from their own airspeed (catalog lift coefficient and area, x1.5 so light rigs fly in a side view); flaps deflect with W/S; rigs with wings drop the automatic mid-air levelling. Gyro stabilisers hold the chassis level with their catalog torque. **Logic (O):** sensors (altimeter, speed, tilt, proximity, lidar, fluid level, item counter, accelerometer) publish their catalog outputs; gates, comparator, math unit, timer, counter, SR latch, delay, PID, key inputs and button panels each read two sources (keys 1-4, any sensor output, any logic output, or a constant) and drive one target (actuator channels 1-4, throttle, brake, thrust, rotors, gyros, flaps); displays show a value over the part. **Controllers** run IronScript: one expression over in0..in3 (Godot Expression syntax plus `a if cond else b`, which is rewritten into arithmetic because Expression silently ignores the condition), typed in the Logic panel with ENTER; TAB picks which input slot `[ ]` changes. **Conveyors** are moving belt surfaces (catalog `items_per_s` x 0.2 m/s) on the rig or at camp that carry loads and the driver. **Mine layer (M)** drops a land mine behind the rig that arms after its catalog delay and goes off under a raider; **smoke launcher (Y)** puts the rig in a 20 s cloud enemies cannot aim through. The camp counts as in reach when any camp part is within 25 m of the rig. **Digging tools:** excavator buckets dig where their edge scrapes through the ground (up to their catalog hardness) and keep the spoil in cargo, so a bucket on a hinged boom is a working excavator; dozer blades cut soil (hardness 1) at their face as the rig pushes and throw it aside. Tracks run on a chain of road wheels, sprockets drive, propellers push, skis slide and the repair welder patches parts using its catalog item.

Every catalog subfamily now has a behaviour:
- **Water:** lakes per world seed with buoyancy and drag. Buoyancy tanks float the rig (alloy ones flood for ballast), screw propellers and paddle wheels drive it, rudders trim it, and dug channels flood.
- **Walkers:** a walker joint with leg segments and a foot under it is a sprung, stepping leg.
- **Deployable bridges.**
- **Docking clamps:** they hold heavy loads, and they re-dock sections dropped by decouplers.
- **Tractor beam:** a long-reach, cable-less winch for loads.
- **Bucket wheels:** they dig.
- **Drill tracks:** they drive as tracks.
- **Cameras:** short-range radar.
- **Lander legs:** they brace like anchors.
- **Drone parts:** frames, modules and brains change the carried drone. Frames set speed, hold, slots and fly, crawl, walk or swim. Modules add drills, a laser, a welder that rebuilds lost parts, guns, a scanner, cargo and batteries. A brain flies it by itself. `tests/progcheck.gd` walks the era 1-2 tree and checks that every unlocked part and recipe can be made.

**Building is crafting:** a part costs its recipe inputs and needs the recipe's machine class within reach (hand, workbench, assembler). Build mode (B) pages through catalog categories (TAB). G switches between building on the rig and on the ground. Ground parts form the **camp**: static structures that share the rig's cargo while the rig is within 25 m.

**Production (K):** machines run the catalog recipe you set (`[` and `]` cycle, 0 stops) at `crafting_speed` x the site's power ratio. **Power:** engines and generators burn fuel items from cargo (1 item = 1 kg); `power_kw` sets supply and demand; batteries buffer. Simplification: engine shaft power counts as usable power.

**Pacing:** `tests/pacing_model.py` turns the live content into era timings. Research costs carry a per-era multiplier (`Research.ERA_COST_SCALE`: era 3 x0.7, era 4 x0.6, era 5 x0.45, era 6 x0.4) so each era takes about 8-9 h with a plausible lab count, against the design targets (each era ~6-10 h; first orbital launch at ~40-60 h of play, ~25 h of it research).

**Research (U):** labs make research points (`rp_per_min`, times power). A node's samples come out of cargo when you start it. Discoveries (the first unit of any item) give +1 point, and destroyed outposts +5. You start with what a scrap salvager knows: `scrapper_basics`, `scrap_construction`, `salvage_wheels`, `steam_power` and `basic_controls`.

**The opening:** the starter rig is scrap plates, a steam engine, a crate, a salvaged machine gun, an open seat and two salvage wheels. Put a Workbench Mk1 on the ground by hand (10 scrap metal) and turn scrap metal into scrap plate. Then build a Research Lab Mk1 and a steam engine to power it, and start on the era-1 tree.

## Status versus the browser prototype


**Ported to C++ / Godot:**

- terrain generation (identical noise, zones and boulders),
- destructible terrain with smooth carving,
- the hidden underground,
- the vehicle physics model and its tuning (spring scaling, gear boost, wheelie control, engine braking, air levelling),
- collision damage (Box2D hit events, per-part HP and cooldown) and suspension over-travel damage; destroyed parts are removed and anything no longer connected to the cockpit is torn loose,
- the driver on foot, with walking, jumping, jetpack, digging and dirt placing,
- winches (several per rig, cable traced to the first solid ground, reel-in with capped force), pistons (prismatic joints, 4 channels), thrusters, rotors with pitch stabiliser, and hover pads (ray-cast springs),
- build mode with connectivity rules and jack stands,
- mining drone (collides with terrain, battery, 20-unit hold, 40 m range, repair beam that works through other parts),
- fuel, cargo capacity and cargo weight, smelting, the dump menu, field wrecks with rare intact parts, and lost parts left as salvage,
- combat: turret, cannon and homing missile pod (auto-aim at the nearest enemy in range); raider outposts every ~300 m that alert, launch scout/gunship/bomber drones and roll out raider buggies inside their territory, with a gun of their own; raider buggies as real Box2D vehicles; bullets, bombs, explosions with Box2D impulses; combat levels for the rig and outposts; loot and wrecks from kills,
- the terrain director: ridge walls sized ~500 m ahead from what the rig can currently climb (winch, thrust-to-weight, big wheels), each with a salvage cache behind it,
- hidden outposts carved 16-26 m into the rock, roaming raider bands that engage, retreat when beaten and regroup,
- radar (600 m), long radar (2000 m) and ground-penetrating radar (reveals 14 m around the rig),
- a minimap strip with terrain, outposts and bands coloured by level relative to yours, wrecks, ridges and enemies,
- drill arm (F, rearmost part only: swings out and sinks a shaft up to 30 m, feeding cargo), ladder (climb with W/S), crusher (doubles smelter output), solar panel, armoured wedge,
- the workshop (C): field forge, Pickaxe Mk II, mining laser, charges, repair all, drone laser Mk II,
- on foot: 1 pickaxe / 2 rifle, G throws an explosive charge,
- command mode (Z): time slows to 0.3x and the camera pulls back; drag to select combat drones, right-click to attack, escort or move; N builds a combat drone, X deploys a turret,
- save and load (F5 / F9): rig, cargo, tools, wrecks, outposts, bands, allies, ridges and every dug or revealed terrain chunk, zstd-compressed in `user://ironroad_save.dat`,
- help (H), pause (P), mouse-wheel zoom,
- the HUD (hull, level, fuel, ore, nearest outpost, drone, wreck labels, dump and workshop menus).

**Still in the prototype only, next to port:**

- the winch's arc aim,
- nothing in the catalog is left without a behaviour; the main gaps left are diving depth with ballast and the content between 10 and 20 km.

The prototype (`rig-prototype/index.html`) remains the tuning reference.



## Notes

- Physics runs at a fixed 120 Hz step with 4 Box2D substeps, independent of frame rate.
- Terrain chunks draw as one small image of whole cells plus triangles for the smooth marching-squares edge cells; one chunk ahead is generated per frame (`IronSim.prewarm`), and cell generation shares per-column work (surface, biome, nearby rocks), which halved the worst chunk spikes.
- Each vehicle is a chassis body carrying many polygon shapes, plus child bodies past joints, plus one body per wheel. Terrain collision is rebuilt only for dirty chunks within ±3 chunks of the vehicle.
- Exporting needs the Godot 4.4.1 export templates (not included).
- Vehicle sound is recorded: `project/audio/` holds seamless engine loops (idle, fast idle, under power, layered by RPM and load) and one-shots (start-up, shut-off, launch, brake squeal, air hiss, doors), cut from the developer's sound library (`E:\AI Projects\Muse\Sounds`). Other effects and the music are synthesized at start-up in `scripts/sfx.gd`, which also keeps a synthesized engine voice as the fallback. Headless runs skip audio.
