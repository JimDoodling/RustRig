"""Checks a continent pack's country.json (what grows where) against its map and its list of kinds.

    python3 check_country.py <pack folder>      for example  rebuild/game/data/maps/north_america

It fails loudly (prints every fault, exits 1) unless:
  the JSON parses and is format 1
  every ecoregion in the pack's map.json but "none" has an entry, and there is no entry the map does not have
      other than the halves of a split
  every stand named anywhere (a kind of ground, open, dense, a high step) exists, and every stand is used
  every kind in every stand, in limits and in scarce is an allowed kind, and every allowed kind is used in
      at least one stand (but a pack that uses another pack's pictures need not use them all)
  every floor is a known kind of floor
  counts and shares are positive numbers (a layer may be empty: [0, {}])
  high steps rise (a step is never lower than the one before it)
  a split names a latitude with north and south, or a longitude with west and east, and both halves are listed

The allowed kinds are the pack's own: the names in ALLOWED below if the pack has a list there (North America's
pictures are still being painted, so its list is fixed here), otherwise the plants in the pack's sprites.json,
or, if that only says it `uses` another pack's pictures, the plants in that pack's sprites.json (the folder
beside it).
Plain Python 3, standard library only.
"""
import json
import os
import sys

# The kinds North America's artists are painting, and the ones it shares with Australia.
NORTH_AMERICA = """
white_spruce black_spruce spire_fir lodgepole_pine ponderosa_pine douglas_fir western_hemlock western_redcedar
sitka_spruce coast_redwood giant_sequoia eastern_white_pine southern_pine pinyon_pine juniper_tree bald_cypress
tamarack mexican_pine conifer_snag krummholz

sugar_maple eastern_oak tulip_poplar live_oak quaking_aspen paper_birch cottonwood river_willow red_alder
california_oak mesquite palo_verde mexican_oak tropical_dry_tree rainforest_canopy ceiba cabbage_palm coconut_palm
royal_palm red_mangrove ohia

saguaro cardon organ_pipe prickly_pear cholla barrel_cactus ocotillo joshua_tree soaptree_yucca agave boojum
creosote big_sagebrush rabbitbrush shadscale brittlebush chamise manzanita scrub_oak saw_palmetto tumbleweed

big_bluestem little_bluestem blue_grama bunchgrass desert_grass cordgrass sawgrass cattail cottongrass_tussock
tundra_heath reindeer_lichen dwarf_birch arctic_willow alder_thicket sword_fern salal rhododendron blueberry_heath
fireweed lupine prairie_flowers corn cotton hay_meadow

glacial_erratic shield_outcrop talus moraine_rubble lava_aa lava_pahoehoe hoodoo slickrock_dome varnished_boulders
karst_pinnacle log_conifer log_boreal driftwood beaver_lodge prairie_dog_town ant_mound ice_block snow_patch

granite_boulder granite_tor granite_sheet granite_mossy sandstone_rock sandstone_ledge sandstone_red_rock
sandstone_red_ledge sandstone_buff_rock sandstone_buff_ledge limestone_pavement limestone_karren limestone_floaters
basalt_rock basalt_heap quartz_blow log_wet log_dry log_arid log_river dead_tree reeds bracken blackberry pasture
dry_grass green_tussock wheat sugar_cane tree_fern

indian_banyan monkeypod plumeria
""".split()
ALLOWED = {"north_america": NORTH_AMERICA}  # pack folder name -> its fixed list of kinds

LAYERS = ("tree", "shrub", "ground", "thing")
GROUNDS = ("plain", "sand", "rock", "creek", "swamp", "salt", "coast", "mangrove", "farm", "ice", "rubble")
FLOORS = ("sand", "clay", "salt", "litter", "grit", "grass", "crop", "mud", "rock", "snow", "moss", "lava", "clinker", "needles", "leaves", "jungle")
MEASURED = ("tree", "shrub", "grass", "crop", "swamp", "bare", "moss", "snow", "built")  # what a layer may follow
LIMIT_SIDES = ("north_of", "south_of", "east_of", "west_of", "or_south_of")
STAND_PARTS = LAYERS + ("about", "stones", "floor", "creeks")
REGION_PARTS = GROUNDS + ("open", "dense", "high")


def is_number(value) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def is_colour(value) -> bool:
    return isinstance(value, str) and len(value) == 6 and all(c in "0123456789abcdefABCDEF" for c in value)


def check(folder: str) -> tuple[list[str], list[str], str]:
    """(the faults, the notes, a one-line count) of the pack in `folder`."""
    faults: list[str] = []
    notes: list[str] = []
    pack = os.path.basename(os.path.normpath(folder))
    try:
        with open(os.path.join(folder, "country.json"), encoding="utf-8") as file:
            data = json.load(file)
    except (OSError, ValueError) as problem:
        return [f"country.json cannot be read: {problem}"], notes, ""
    try:
        with open(os.path.join(folder, "map.json"), encoding="utf-8") as file:
            mapped = [name for name in json.load(file)["country"]["ecoregions"] if name != "none"]
    except (OSError, ValueError, KeyError) as problem:
        return [f"map.json's country.ecoregions cannot be read: {problem}"], notes, ""

    painted = None
    borrowed = False   # the pictures are another pack's
    sprites = os.path.join(folder, "sprites.json")
    if os.path.exists(sprites):
        try:
            with open(sprites, encoding="utf-8") as file:
                listed = json.load(file)
            if "uses" in listed:
                borrowed = True
                sprites = os.path.join(os.path.dirname(os.path.normpath(folder)), listed["uses"], "sprites.json")
                with open(sprites, encoding="utf-8") as file:
                    listed = json.load(file)
            painted = list(listed["plants"])
        except (OSError, ValueError, KeyError) as problem:
            faults.append(f"{sprites} cannot be read: {problem}")
    if pack in ALLOWED:
        allowed = list(ALLOWED[pack])
        source = "the fixed list in check_country.py"
        if len(set(allowed)) != len(allowed):
            faults.append("the fixed list of kinds names a kind twice")
    elif painted is not None:
        allowed = painted
        source = sprites if borrowed else "sprites.json"
    else:
        return faults + [f"no list of kinds for the pack {pack}: it has no sprites.json and no list in ALLOWED"], notes, ""
    allowed_set = set(allowed)

    if data.get("format") != 1:
        faults.append(f"format is {data.get('format')!r}, not 1")
    for part in ("about", "layers", "telling", "floors", "patchiness", "limits", "stands", "ecoregions"):
        if part not in data:
            faults.append(f"there is no \"{part}\"")
    if not isinstance(data.get("about", ""), str) or not data.get("about", "x").strip():
        faults.append("the file's about is empty")
    stands = data.get("stands", {})
    regions = data.get("ecoregions", {})

    # layers: what each follows
    for layer in LAYERS:
        rule = data.get("layers", {}).get(layer)
        if not isinstance(rule, dict) or not isinstance(rule.get("follows"), dict) or not is_number(rule.get("least")):
            faults.append(f"layers.{layer} needs follows and least")
            continue
        for what, much in rule["follows"].items():
            if what not in MEASURED:
                faults.append(f"layers.{layer} follows \"{what}\", which the map does not measure")
            elif not is_number(much) or much <= 0:
                faults.append(f"layers.{layer} follows {what} by {much!r}, which is not a positive number")
    for layer in data.get("layers", {}):
        if layer not in LAYERS:
            faults.append(f"layers has \"{layer}\", which is not a layer")
    for name, value in data.get("telling", {}).items():
        if name == "coast_not_on":   # the surfaces that keep their own ground by the sea
            if not isinstance(value, list) or not all(isinstance(surface, str) for surface in value):
                faults.append(f"telling.coast_not_on is {value!r}, not a list of the map's surfaces")
        elif name == "high_not":   # the kinds of ground that height does not change (short of high_not_under_m)
            if not isinstance(value, list) or not all(ground in GROUNDS for ground in value):
                faults.append(f"telling.high_not is {value!r}, not a list of kinds of ground")
        elif name != "about" and (not is_number(value) or value <= 0):
            faults.append(f"telling.{name} is {value!r}, not a positive number")
    for name, value in data.get("patchiness", {}).items():
        if name != "about" and (not is_number(value) or value <= 0):
            faults.append(f"patchiness.{name} is {value!r}, not a positive number")

    # stands
    used_kinds: set[str] = set()
    for name, stand in stands.items():
        if not isinstance(stand, dict):
            faults.append(f"stand {name} is not a set of layers")
            continue
        for part in stand:
            if part not in STAND_PARTS:
                faults.append(f"stand {name} has \"{part}\", which is not a part of a stand")
        if "creeks" in stand and stand["creeks"] not in ("wet", "some", "dry"):   # how readily its washouts hold water (Flora.CREEKS)
            faults.append(f"stand {name}: its creeks are {stand['creeks']!r}, not wet, some or dry")
        if not isinstance(stand.get("about"), str) or not stand["about"].strip():
            faults.append(f"stand {name} has no about")
        for layer in LAYERS:
            if layer not in stand:
                continue
            row = stand[layer]
            if not isinstance(row, list) or len(row) not in (2, 3) or not is_number(row[0]) or not isinstance(row[1], dict):
                faults.append(f"stand {name}: {layer} is not [plants to a hectare, {{kind: share}}, (least)]")
                continue
            if row[0] < 0 or (row[1] and row[0] <= 0):
                faults.append(f"stand {name}: {layer} has {row[0]!r} plants to a hectare, which is not a positive number")
            if row[0] > 0 and not row[1]:
                faults.append(f"stand {name}: {layer} has {row[0]!r} plants to a hectare but names no kinds")
            if len(row) == 3 and (not is_number(row[2]) or not 0.0 <= row[2] <= 1.0):
                faults.append(f"stand {name}: {layer} thins to {row[2]!r}, which is not a share from 0 to 1")
            for kind, share in row[1].items():
                used_kinds.add(kind)
                if kind not in allowed_set:
                    faults.append(f"stand {name}: {layer} has \"{kind}\", which is not an allowed kind")
                if not is_number(share) or share <= 0:
                    faults.append(f"stand {name}: {layer} gives {kind} a share of {share!r}, which is not a positive number")
        if "stones" in stand:
            stones = stand["stones"]
            if not isinstance(stones, list) or len(stones) != 2 or not is_number(stones[0]) or not 0.0 < stones[0] <= 1.0 or not is_colour(stones[1]):
                faults.append(f"stand {name}: stones is not [a share over 0 up to 1, a colour]")
        if "floor" in stand:
            floor = stand["floor"]
            if not isinstance(floor, list) or len(floor) != 3 or not is_number(floor[1]) or not 0.0 < floor[1] <= 1.0 or not is_colour(floor[2]):
                faults.append(f"stand {name}: floor is not [a kind, how strongly over 0 up to 1, a colour]")
            elif floor[0] not in FLOORS:
                faults.append(f"stand {name}: its floor is \"{floor[0]}\", which is not a kind of floor")

    # limits and scarce
    for kind, limit in data.get("limits", {}).items():
        if kind not in allowed_set:
            faults.append(f"limits names \"{kind}\", which is not an allowed kind")
        if not isinstance(limit, dict) or not limit:
            faults.append(f"limits.{kind} is empty")
            continue
        for side, degrees in limit.items():
            if side not in LIMIT_SIDES:
                faults.append(f"limits.{kind} has \"{side}\", which is not a side of a limit")
            elif not is_number(degrees):
                faults.append(f"limits.{kind}.{side} is {degrees!r}, not a number of degrees")
        if all(is_number(limit.get(side)) for side in ("north_of", "south_of")) and limit["north_of"] >= limit["south_of"]:
            faults.append(f"limits.{kind} is north of {limit['north_of']} and south of {limit['south_of']}: nowhere")
        if all(is_number(limit.get(side)) for side in ("east_of", "west_of")) and limit["east_of"] >= limit["west_of"]:
            faults.append(f"limits.{kind} is east of {limit['east_of']} and west of {limit['west_of']}: nowhere")
        if kind in allowed_set and kind not in used_kinds:
            faults.append(f"limits names {kind}, which no stand has")
    for kind, share in data.get("scarce", {}).items():
        if kind == "about":
            continue
        if kind not in allowed_set:
            faults.append(f"scarce names \"{kind}\", which is not an allowed kind")
        if not is_number(share) or share <= 0:
            faults.append(f"scarce.{kind} is {share!r}, not a positive number")
    for kind in allowed:
        if kind not in used_kinds and not borrowed:
            faults.append(f"the kind {kind} is allowed but no stand has it")

    # ecoregions
    used_stands: set[str] = set()
    halves: set[str] = set()

    def named(stand, region: str, where: str) -> None:
        if not isinstance(stand, str) or stand not in stands:
            faults.append(f"{region}: {where} names the stand {stand!r}, which is not listed")
        else:
            used_stands.add(stand)

    for name, region in regions.items():
        if not isinstance(region, dict):
            faults.append(f"{name} is not a set of kinds of ground")
            continue
        if "split" in region:
            cut = region["split"]
            if len(region) != 1:
                faults.append(f"{name} is split, so it can name nothing else")
            if not isinstance(cut, dict):
                faults.append(f"{name}: split is not a cut")
                continue
            if is_number(cut.get("lat")) and set(cut) == {"lat", "north", "south"}:
                parts = (cut["north"], cut["south"])
            elif is_number(cut.get("lon")) and set(cut) == {"lon", "west", "east"}:
                parts = (cut["west"], cut["east"])
            else:
                faults.append(f"{name}: a split is {{lat, north, south}} or {{lon, west, east}}")
                continue
            if parts[0] == parts[1]:
                faults.append(f"{name}: both halves of its split are {parts[0]}")
            for part in parts:
                if part not in regions:
                    faults.append(f"{name} is split into \"{part}\", which is not listed")
                elif "split" in regions[part]:
                    faults.append(f"{name} is split into \"{part}\", which is split again")
                elif part in halves:
                    faults.append(f"\"{part}\" is a half of two splits")
                halves.add(part)
            continue
        for part in region:
            if part not in REGION_PARTS:
                faults.append(f"{name} has \"{part}\", which is not a kind of ground")
        if "plain" not in region:
            faults.append(f"{name} has no plain")
        for ground in GROUNDS:
            if ground in region:
                named(region[ground], name, ground)
        for which in ("open", "dense"):
            if which in region:
                rule = region[which]
                if not isinstance(rule, list) or len(rule) != 2 or not is_number(rule[0]) or not 0.0 < rule[0] <= 1.0:
                    faults.append(f"{name}: {which} is not [a share of the ground under trees, a stand]")
                else:
                    named(rule[1], name, which)
        if "open" in region and "dense" in region and is_number(region["open"][0]) and is_number(region["dense"][0]) \
                and region["open"][0] > region["dense"][0]:
            faults.append(f"{name}: its open stand reaches above where its dense stand begins")
        before = None
        for step in region.get("high", []):
            if not isinstance(step, list) or len(step) not in (2, 3) or not is_number(step[0]):
                faults.append(f"{name}: a high step is not [metres, a stand, (the least share under trees)]")
                continue
            named(step[1], name, f"the high step at {step[0]} m")
            if len(step) == 3 and (not is_number(step[2]) or not 0.0 < step[2] <= 1.0):
                faults.append(f"{name}: the high step at {step[0]} m needs {step[2]!r} of the ground under trees, which is not a share")
            if before is not None and step[0] < before:
                faults.append(f"{name}: its high steps fall from {before} m to {step[0]} m")
            before = step[0]

    for name in mapped:
        if name not in regions:
            faults.append(f"nothing is listed for the ecoregion {name}")
    for name in regions:
        if name not in mapped and name not in halves:
            faults.append(f"{name} is listed, but it is neither an ecoregion of the map nor a half of a split")
        if name in mapped and name in halves:
            faults.append(f"{name} is an ecoregion of the map and also a half of a split")
    for name in stands:
        if name not in used_stands:
            faults.append(f"the stand {name} is used nowhere")

    if painted is not None and pack in ALLOWED:
        unpainted = sorted(used_kinds - set(painted))
        if unpainted:
            notes.append(f"sprites.json has no pictures yet for: {', '.join(unpainted)}")
    splits = sum(1 for region in regions.values() if isinstance(region, dict) and "split" in region)
    count = (f"{len(stands)} stands; {len(mapped)} ecoregions of the map, {len(regions)} entries ({splits} split, {len(halves)} halves); "
             f"{len(used_kinds)} kinds used of {len(allowed)} allowed (from {source}); {len(data.get('limits', {}))} limits")
    return faults, notes, count


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    folder = sys.argv[1]
    faults, notes, count = check(folder)
    print(f"check_country: {os.path.join(folder, 'country.json')}")
    if count:
        print(f"  {count}")
    for note in notes:
        print(f"  note: {note}")
    if faults:
        for fault in faults:
            print(f"  FAULT: {fault}")
        print(f"FAILED: {len(faults)} fault{'s' if len(faults) != 1 else ''}")
        return 1
    print("OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
