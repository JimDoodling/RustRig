class_name GameTune
extends RefCounted
## Game-feel multipliers the developer tools (F12) set live: how hard things hit, how tough and how frequent enemies
## are, how fast fuel burns, research runs and digging bites, how much loot drops. Everything defaults to 1 (the game
## as designed) and is saved with the dev panel's settings.

## [key, label, step, min, max, default]
const DEFS := [
	["dmg_taken", "Damage the rig takes x", 0.1, 0.0, 5.0, 1.0],
	["crash_dmg", "Crash damage x", 0.1, 0.0, 5.0, 1.0],
	["enemy_dmg", "Enemy damage x", 0.1, 0.0, 5.0, 1.0],
	["enemy_hp", "Enemy toughness x", 0.1, 0.1, 5.0, 1.0],
	["encounter_rate", "Encounter frequency x", 0.1, 0.0, 5.0, 1.0],
	["encounter_size", "Encounter size x", 0.1, 0.2, 4.0, 1.0],
	["loot", "Loot x", 0.1, 0.1, 5.0, 1.0],
	["fuel_burn", "Fuel burn x", 0.1, 0.0, 5.0, 1.0],
	["research_speed", "Research speed x", 0.25, 0.25, 20.0, 1.0],
	["mining_speed", "Digging speed x", 0.25, 0.25, 10.0, 1.0],
]
static var values := {}
static var god := false

static func g(k: String) -> float:
	if values.has(k):
		return float(values[k])
	for d in DEFS:
		if d[0] == k:
			return float(d[5])
	return 1.0

## damage to the player's rig or driver after the god-mode and damage-taken settings
static func taken(dmg: float) -> float:
	return 0.0 if god else dmg * g("dmg_taken")
