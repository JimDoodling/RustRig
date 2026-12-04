IRONROAD 1.3.0 (Windows)
========================

Build a rig from scrap and drive it east, 20 km along the Ironroad, to the terminus at the end of the road.

To play: keep IRONROAD.exe, IRONROAD.pck (the game data) and libironroad.windows.template_release.x86_64.dll in
the same folder, and run IRONROAD.exe. It needs a 64-bit Windows 10 or 11 PC. It uses Vulkan, and switches to OpenGL by itself on graphics
cards without Vulkan; to force OpenGL, start it as: IRONROAD.exe --rendering-driver opengl3. On a slow PC, Esc >
Settings offers Visual detail: Flat and a 30 fps cap. To check an install, run IRONROAD.exe -- --smoke: it starts the
game, drives a few seconds, saves to its own test file and prints SMOKE PASSED.

First steps: the goal line under the map strip (the Road Log) tells you what to do next, and each goal shows a hint
as it opens. Press H in the game for every control. Esc pauses the game and opens Settings: window, frame cap, detail,
camera, the master, effects and music volume, and key bindings. A gamepad also works: the left stick drives, A
brakes, B gets out, Y builds and Start opens the menu.

  A / D ............. drive          Space ....... brake (on foot: jump)   W / S ... tilt
  Up / Down ......... shift gear (manual gearbox)    Left / Right or R .. LO / HI range
  Mouse + left button (driving) ..... aim and fire the rig's guns
  E ................. get out or board                B ........... build mode (in the cab or on foot)
  W against the rig (on foot) ....... climb it       hold F at a wreck: salvage    Q ... drone
  Left mouse (on foot)  dig / rifle   T ............ winch to the cursor   Backspace ... recover the rig
  K / U / C ......... production / reverse engineering / workshop        F5 / F9 ..... save / load

You start with a worn-out scrap truck: a weak diesel, a bumper winch and a spare tyre. You know only its own parts
and a few camp basics. Anything else you build you first have to find (salvage wrecks, loot raiders, trade) and take
apart in a research lab (U: reverse engineering); after that you can build as many as your materials allow. Build
mode works in the cab or on foot: click a part on the rig to pick it up and move it (right click or Esc puts
away what is in hand).

Driving: a rig's top speed comes from its engines' power for its weight, so better engines and lighter builds are
faster. Every rig has a four-speed gearbox (automatic or manual, on the dash panel or the arrow keys) and a HI/LO
range: high range bogs down in sand, mud, snow and tar, low range pulls through slowly. Rounds fly in true arcs from
the muzzle, so aim a little high at range.

The road is long and the world is made as you drive it. Each land lasts about five minutes of driving (a banner names
it as you arrive), and trouble comes at random, minutes apart. The land you leave behind fades into the dark: go back
past it and raiders and beasts swarm you, so the way is always forward.

The land is different for every world: hills, mountain ridges, valleys, mesas, dunes, marsh, snowfields and salt
pans, with rock ledges and overhangs on rough ground. The HUD shows what you are driving on. Tyres sink into mud,
snow, sand and wet soil (deepest in wet mud) and it drags at them; mud and snow are slippery too. Sand slumps into
holes dug under it, and the rock below is layered stone: granite needs a better drill than the hand tools. Raiders, drone flights and the occasional warlord
find you at random, more often and in greater numbers the farther you go and the stronger your rig gets.
Rain rolls in over green country and soaks the ground; blizzards, sandstorms and dust devils push the rig about. Lakes
freeze in the cold (heavy rigs crack the ice), creeks cross wet country and tar pits lie in hot hollows. Balloon wheels
float over soft ground and spiked tyres grip ice. Raiders come as scout bikes, rammers, gun trucks, convoys, ridge
ambushes and scavengers racing you to wrecks, more of them at night; raze their camps and they come for revenge.
Wildlife roams by biome (some of it hunts you; carcasses render to crude oil). Buried stashes lie in caves: dig, or
use ground radar. Trading posts and travelling caravans sell parts for scrap metal, buy your salvage and offer
bounties: stop beside one and press N. Caravans get raided too: save them for a reward.
Past 12 km, mobile cities crawl the wastes: rust-built towns on tracks, 75 m long, lit up at night. Park alongside
one to trade (the biggest market on the road), have the rig repaired and buy fuel. A city is sometimes under siege when
you arrive: drive the raiders off and it rewards you, and sells to you at a friend's prices from then on.
Fog banks drift over wet country and hide what is close; thunderstorms fork lightning down, and it finds tall rigs.
Dig, and loose ground and soil walls slump back into the hole as it gets deep.
Between 10 and 20 km six named landmarks of the old road tell their story and each hides a relic stash.

After the terminus the end-game opens: grow your rig into a mobile base (platform frames, a market module that lets
you trade anywhere, a workshop machine, crew quarters and a drone hangar; the Wasteland Bastion preset is one ready-made), hunt, trade, raze fortresses and bring
down a raider Titan.

The game saves when you quit, autosaves while you drive, and continues from your last save at the next start.
Saves and settings are kept in %APPDATA%\Godot\app_userdata\IRONROAD.

After the terminus the road goes on, harder, with a marker every 5 km. Or start New Game+ from the menu: a new
world, keeping the parts you know and your rig.

Built with Godot Engine 4.4, Box2D 3 and godot-cpp, all under the MIT licence. All art, sound and music were made
for this game. Engine, brake and door sounds are recordings from a royalty-free sound library; the other effects
and the music are synthesized live.
