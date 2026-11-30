# IRONROAD (Godot 4 build)

Side-scrolling vehicle construction, mining and industry game. This is the production codebase: **Godot 4.4** for rendering, UI and gameplay scripts, plus a **C++ GDExtension sim core** that owns a **Box2D v3** physics world, as set out in the design document.

## Layout

| Path | What |
| --- | --- |
| `extension/src/terrain.*` | Procedural destructible terrain: density chunks (32×320 cells, 0.25 m), marching-squares collision and render meshes, terrain zones (plains, rolling, rock garden, badlands), caves, ores, boulders, digging, fog of the underground |
| `extension/src/iron_sim.*` | `IronSim` node exposed to Godot: owns the Box2D v3 world, runs a fixed 120 Hz step, builds vehicles from part lists (merged chassis body + sprung, motorised wheel joints), load-scaled suspension, gear boost, wheelie control, air levelling, jack stands |
| `extension/SConstruct` | Builds Box2D (C17, -O2) + sim core against godot-cpp into `project/bin/` |
| `project/` | Godot project: `scenes/main.tscn`, `scripts/main.gd` (input, camera, terrain meshes, build mode), `vehicle_view.gd`, `hud.gd`, `sky_view.gd`, `parts.gd` |
| `thirdparty/` | `godot-cpp` (tag godot-4.4-stable), `box2d` (v3, MIT) |

## Windows

The Windows sim core DLL is prebuilt in `project/bin/`, so you only need Godot to play.

1. In PowerShell, from this folder: `powershell -ExecutionPolicy Bypass -File .\setup_windows.ps1`. It downloads Godot 4.4.1 into `tools\`, checks the checksum, imports the project and starts the game.
2. Afterwards, `play_windows.bat` runs the game and `play_windows.bat editor` opens the Godot editor.
3. To change the C++ sim core: `setup_windows.ps1 -Dev` installs Python, SCons and the Visual Studio C++ build tools (via winget) and rebuilds; `build_windows.bat` rebuilds after that.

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

Headless test: drives, digs, walks and jetpacks, drops the rig 9 m for crash damage, then exercises pistons, winch, drone, repair, smelting, dump/salvage, combat, bands, ridges, hidden caverns, ground radar, workshop, allies, command mode, charges, drill arm, ladder, crusher, solar and a save/load round trip. Add `--trace` after `--autotest` for per-frame diagnostics.

```bash
GODOT=/path/to/Godot_v4.4.1-stable_linux.x86_64 ./run_tests.sh
```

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
- loading the full 999-part catalog from `rig-design/content/`.

The prototype (`rig-prototype/index.html`) remains the tuning reference.

**Content:** `rig-design/content/` holds the full 999-part catalog, recipes and research tree. `parts.gd` is a 10-part slice using the same fields, and the next step is loading that catalog directly.

## Notes

- Physics runs at a fixed 120 Hz step with 4 Box2D substeps, independent of frame rate.
- Each vehicle is one chassis body carrying many polygon shapes, plus one body per wheel. Terrain collision is rebuilt only for dirty chunks within ±3 chunks of the vehicle.
- Exporting needs the Godot 4.4.1 export templates (not included).
