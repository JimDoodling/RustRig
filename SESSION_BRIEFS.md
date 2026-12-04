# IRONROAD: briefs for parallel sessions

**Status 2026-12-02:** the four briefs from the night of 2026-12-01 are DONE in the main session (version 1.3.0):
- more raider kinds and random encounters, and wildlife by biome
- travelling traders, trading posts and bounties
- the end-game mobile base, the Titan and the end-game goal chain
- painted raider outposts, world art and 369 painted part skins

**Also done 2026-12-02 (main session):**
- progression: salvage only (find a part, reverse-engineer it), a weak starter, power-for-weight top speed, a four-gear
  gearbox (auto or manual) with HI/LO range, and soft ground that bogs high range
- player-aimed guns and ballistic shots
- climbing instead of the jetpack, and building on foot
- moving any part, and free-placed wheels that still drive
- biomes about five minutes apart, a dark and lawless land behind the frontier, and land banners
- fog banks and thunderstorms
- slumping dug walls, smoothed terrain edges, and dugout interiors made of the same ground
- layered backdrops (redrock and pinewood), and a generated foreground layer
- mobile cities from 12 km (four named towns, the biggest markets, repairs and fuel) with raider sieges
- the art pipeline in `tools/art_pipeline` (BACKDROPS.md)

**Ideas still open**, each a possible session:
- **Mobile cities:** wheels that turn (the wheel art needs splitting from its strut), and climbing onto the decks.
- **Backdrops:** layered sets for the other biomes (tundra, jungle, desert dunes, volcanic) with the saved pipeline.
- **Free-placed parts:** painted wheels spin as plain tyres, and free wheels take no damage.
- **Parts:** paint the parts left procedural: weapons, rotors, arms, joints and legs. These need split or animated
  art, like the weapon re-pass that splits guns into mount and barrel.
- **Wildlife art:** the elk and locust swarm the creature sheet dropped, and painted wildlife variants for tundra and
  jungle.
- **Mobile-base presets:** DONE: the "Wasteland Bastion" preset (42 parts, counts as a mobile base). Also done: a refinery
  module and a hangar deck module.
- **Story beats between 10 and 20 km:** DONE: six named landmarks (`scripts/story.gd`) with lore banners, relic
  stashes and an end-game goal. Still open: painted landmark art of their own (they reuse the world art).
- **Balance:** a pass over trade prices, bounty rewards and encounter rates using a long soak with an autopilot that
  trades and salvages.

Shared context: Godot 4.4.1 + C++ GDExtension (Box2D). Tests: `GODOT="$PWD/tools/Godot_v4.4.1-stable_win64_console.exe"
bash run_tests.sh` from `ironroad/`. Notes: the side-session notes folder (`worldgen-notes.md`). Don't commit. The user
decides Krea spend (Turbo sheets, about 2 CU each).
