class_name FuelUse
extends RefCounted
## The fuel an engine burns on a drive, from the work done in its cylinders: what it puts out, and what its
## own friction takes. A heavy rig, soft ground and a climb all ask more of it, and so burn more; with the
## throttle shut on a run downhill it burns nothing.

var kind := "petrol"     # what it burns
var litres := 0.0        # burned since last taken (take)
var metres := 0.0        # and driven
var _per_joule := 0.0    # litres for each joule of work in the cylinders
var _friction := 0.0     # N m of the engine's own friction at rest
var _friction_per_rad := 0.0


## engine: the engine part's "engine" lines (PartsCatalog); fuels: Haulage.fuel.
func setup(engine: Dictionary, fuels: Dictionary) -> void:
	kind = engine.get("fuel", "petrol")
	_per_joule = float(engine.get("litres_per_kwh", fuels[kind]["litres_per_kwh"])) / 3.6e6
	_friction = engine["friction_nm"]
	_friction_per_rad = float(engine["friction_nm_per_1000rpm"]) / (1000.0 * TAU / 60.0)


## Call after every physics step with RigSim.rig_readings().
func burn(readings: Dictionary, delta: float) -> void:
	var speed: float = readings["engine_speed"]
	metres += absf(readings["speed"]) * delta
	if speed <= 0.0:
		return
	var worked: float = float(readings["engine_torque"]) + _friction + _friction_per_rad * speed   # N m in the cylinders
	litres += maxf(worked, 0.0) * speed * delta * _per_joule


## What was burned and driven since this was last asked: [litres, metres].
func take() -> PackedFloat64Array:
	var out := PackedFloat64Array([litres, metres])
	litres = 0.0
	metres = 0.0
	return out
