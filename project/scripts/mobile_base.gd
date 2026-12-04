class_name MobileBase
## A rig grows from a truck into a mobile base: a travelling platform with dozens of parts that carries its own market
## (built-in trading: N anywhere), a workshop machine, crew quarters and a drone hangar. Once it has all four and
## NEED_PARTS parts it counts as a mobile base: caravans seek it out more often and the Road Log's end-game chain asks
## for it. Pure helpers over a part list.

const NEED_PARTS := 40
const NEEDS := ["market", "workshop", "quarters", "hangar"]

static func check(parts: Array) -> Dictionary:
	var has := {"market": false, "workshop": false, "quarters": false, "hangar": false}
	for p in parts:
		var d := Parts.def(String(p.t))
		match String(d.get("role", "")):
			"market":
				has.market = true
			"machine", "lab":
				has.workshop = true
			"dronebay":
				has.hangar = true
		if String(d.get("sub", "")) == "habitation":
			has.quarters = true
	var ok: bool = parts.size() >= NEED_PARTS and has.values().all(func(v): return v)
	return {"has": has, "n": parts.size(), "ok": ok}

static func has_market(parts: Array) -> bool:
	for p in parts:
		if String(Parts.def(String(p.t)).get("role", "")) == "market":
			return true
	return false

## the HUD line: what the rig still needs to count as a mobile base
static func line(mb: Dictionary) -> String:
	if mb.get("ok", false):
		return "MOBILE BASE · %d parts" % int(mb.n)
	var bits := []
	for k in NEEDS:
		bits.append(("+" if mb.has[k] else "-") + k)
	return "Base   %s · %d/%d parts" % [" ".join(bits), int(mb.n), NEED_PARTS]
