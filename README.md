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

## Build and run

```bash
./build.sh            # debug GDExtension -> project/bin/libironroad.linux.template_debug.x86_64.so
./build.sh release    # optimised build
```

Open `project/` in Godot 4.4 (or run `godot4 --path project`).

**Controls:**

- Drive: A/D, Space brake, W/S tilt.
- Dig: hold left mouse button near the rig.
- Build mode: B. Pick a part with 1–9, R rotates, left mouse places, right mouse removes. The rig is held on jack stands while building and lifted clear of the ground before it is set down.

Headless smoke test (drives 600 frames, digs, checks the terrain changed):

```bash
GODOT=/path/to/Godot_v4.4.1-stable_linux.x86_64 ./run_tests.sh
```

## Status versus the browser prototype

**Ported to C++ / Godot:**

- terrain generation (identical noise, zones and boulders),
- destructible terrain with smooth carving,
- the hidden underground,
- the vehicle physics model and its tuning (spring scaling, gear boost, wheelie control, engine braking, air levelling),
- build mode with connectivity rules and jack stands,
- the HUD.

**Still in the prototype only, next to port:**

- on-foot driver and jetpack,
- mining drone and repair beam,
- shaft drill arm, winches (multi-hook), pistons, rotors, hover pads, thrusters,
- smelting, crafting, dumping and salvage,
- enemies (drones, raider buggies, bands, outposts with combat levels), radar and ground radar, command mode,
- terrain director ridges,
- collision and suspension damage.

The prototype (`rig-prototype/index.html`) remains the tuning reference.

**Content:** `rig-design/content/` holds the full 999-part catalog, recipes and research tree. `parts.gd` is a 10-part slice using the same fields, and the next step is loading that catalog directly.

## Notes

- Physics runs at a fixed 120 Hz step with 4 Box2D substeps, independent of frame rate.
- Each vehicle is one chassis body carrying many polygon shapes, plus one body per wheel. Terrain collision is rebuilt only for dirty chunks within ±3 chunks of the vehicle.
- Exporting needs the Godot 4.4.1 export templates (not included).
