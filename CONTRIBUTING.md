# Contributing to IRONROAD

Thanks for helping. IRONROAD is a side-scrolling build-a-rig, mining and driving game in Godot 4.4.1 with a C++
physics core (Box2D v3). It will be sold on Steam; the code is open source (MIT), the art and data are not (see
`ASSETS-LICENSE.md`).

## Getting set up (Windows)

1. Clone the repository.
2. In PowerShell, from the repository folder:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\setup_windows.ps1
   ```

   This downloads the Godot 4.4.1 editor into `tools/` (the official build, checked against its published SHA-512),
   imports the assets and starts the game. The built sim core DLL is already in `project/bin/`.
3. To change the C++ sim core, run `setup_windows.ps1 -Dev` once (it installs Python, SCons and the Visual Studio C++
   build tools), then `build_windows.bat`. On Linux: `./build.sh`.

## The editors

- **Godot editor:** `play_windows.bat editor` opens the project in Godot 4.4.1 (use exactly this version).
- **Asset Studio:** `asset_studio.bat` opens IRONROAD's own asset editor (`project/scenes/studio.tscn`): browse every
  asset, build backdrop layers, masks and blends. It reimports what you changed when it closes.
- **Art pipeline:** Python scripts in `tools/art_pipeline/` (see `BACKDROPS.md` there) cut, heal and wrap painted art.

## Tests

From the repository folder, in Git Bash:

```bash
GODOT="$PWD/tools/Godot_v4.4.1-stable_win64_console.exe" bash run_tests.sh
```

All tests must pass before a pull request is merged. Add or extend a test for what you change.

## Pull requests

- Branch from `main`, keep each pull request to one change, and say what it does and how you checked it.
- Keep `scripts/main.gd` edits small; put new systems in their own script.
- Generic designs only: no real brands, logos or trademarks in art or names.

## Your contributions and the commercial game

IRONROAD will be sold. By opening a pull request you agree that:

- code you contribute is licensed under the MIT licence, like the rest of the code, and
- art, audio, data or other content you contribute may be used, changed and sold as part of IRONROAD, by its
  owner, forever and without payment, and you have the right to give that permission (it is your own work, or you
  have the rights to it).

You keep the copyright in your own work. Contributors are credited in the game.
