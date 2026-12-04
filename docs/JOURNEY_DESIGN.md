# IRONROAD: the long journey, as a design

The user's goal (2026-12-02): a game you spend a long time in, zoning out in a zen kind of play. A long drive with
occasional people, fights, loot and discoveries. Many lands, backdrops and foreground vegetation pass by, along with
waterfalls, wildfires and random sights, all of it generated art.

## What journey games do (research notes)

- **Slow Roads** (browser): endless procedurally generated scenic roads with configurable seasons and light. It has
  no goals and is made for long, cathartic drives. Lesson: scenery that keeps changing is enough to hold attention
  when the drive itself feels good.
- **The Long Drive:** a randomly generated desert, so wide its edges are hard to reach. You keep a shabby car going,
  manage supplies and push on. Lesson: the vehicle is your home and your progress, and keeping it running is the
  quiet loop between events.
- **Keep Driving** (2025, pixel art): a '90s road trip RPG. Hitchhikers trade mixtapes and snacks for a ride, the road
  throws small problems at you (potholes, a slow tractor) and the odd strange boss. Lesson: meeting people, and the
  small trades and stories they bring, gives a journey its texture. Reviewers liked its calm but wanted "a few more
  potholes", so calm needs a little friction.
- **Pacific Drive:** the car is your only companion, and repairing and upgrading it is the progression. Each drive
  pushes into stranger country. Lesson: tie progression to the vehicle, and make the land get stranger and more
  dangerous the further you go.
- **Death Stranding:** traversal is the game. Terrain is the obstacle, and planning a route is the puzzle. Lesson:
  ground that changes how you drive (sand, mud, snow, slopes) makes the journey something you play, not just watch.
- **Road 96:** randomly arranged scenes and characters keep every trip different. Lesson: random encounters with
  distinct people beat repeated generic ones.
- **Outbound** (a warning): slow travel combined with slow respawns became tedious. Lesson: slowness needs
  variety. Repetition, not slowness, is what kills a journey.
- **Dragon's Dogma 2:** the director built the map so the trip itself is the fun, with no fast travel. Lesson: if the
  journey is the point, don't let it be skipped. Put things worth seeing along the way.

## How IRONROAD applies it

1. **The rig is home and progression.** You start with a weak truck and earn every part by finding it and
   reverse-engineering it. Better engines, gearing and range let you go further into harder country.
2. **Scenery always changes.** Each biome lasts about five minutes of driving, the backdrops are layered (far, mid,
   near), and a foreground passes in front of the rig: grass, trees, and later ruins and roadside life. Add sights:
   waterfalls, wildfires, storms, fog, mobile cities at the edge of sight.
3. **Ground you play.** High range bogs in soft ground, so you pick a gear and a line. Dug walls slump.
4. **People, not generic spawns.**
   - Roadside traders and travelling caravans set up on both sides of the road, so you drive between them.
   - Stop and talk: trade, and hear rumours ("I saw a wreck about three km east", "raiders camped past the old
     overpass").
   - A rumour can become your destination, shown on the HUD and the map strip. It really is there when you get
     there.
5. **Calm with friction.** Long quiet stretches (encounters are minutes apart, at random), then a siege, an ambush or
   a thunderstorm. The land behind you is dangerous, so you always want to move forward.
6. **Loot as discovery.** Wrecks, stashes and landmarks along the way, and the rumours point to some of them.
7. **Lands that tell a story.** An abandoned highway, a ruined city and a rural town, overgrown and decayed, between
   the wild biomes.

## Art

Everything visual is generated with the pipeline in `tools/art_pipeline/BACKDROPS.md`: Krea Turbo sheets on magenta,
keyed, split, cleaned and tiled.
