"""Which plants and things each continent pack is painted with, and the painters that make them.

Australia's are plants.KINDS. North America's are its own modules' kinds, with the Australian-painted
kinds that serve there as they are (stone is stone, and a fallen log is a fallen log)."""
import forms
import mounds
import na_broadleaf
import na_conifers
import na_dryland
import na_ground
import na_things
import plants
import stone
import timber
import tufts
import wood

SERVE_IN_NORTH_AMERICA = (
    "granite_boulder", "granite_tor", "granite_sheet", "granite_mossy", "sandstone_rock", "sandstone_ledge", "sandstone_red_rock",
    "sandstone_red_ledge", "sandstone_buff_rock", "sandstone_buff_ledge", "limestone_pavement", "limestone_karren", "limestone_floaters",
    "basalt_rock", "basalt_heap", "quartz_blow", "log_wet", "log_dry", "log_arid", "log_river", "dead_tree", "reeds", "bracken",
    "blackberry", "pasture", "dry_grass", "green_tussock", "wheat", "sugar_cane", "tree_fern",
)
NORTH_AMERICA = (na_conifers, na_broadleaf, na_dryland, na_ground, na_things)

KINDS = {
    "australia": plants.KINDS,
    "north_america": {**{kind: plants.KINDS[kind] for kind in SERVE_IN_NORTH_AMERICA}, **{kind: spec for module in NORTH_AMERICA for kind, spec in module.KINDS.items()}},
}

# name -> how it grows a plant from (rng, spec), how far its top leans in a steady breeze as a share of its
# height (stone does not move), and whether it lies on the ground and takes its slope (a plant stands upright)
PAINTERS = {
    "tree": {"grow": wood.grow, "sway": 0.012, "lies": False},
    "tussock": {"grow": tufts.tussock, "sway": 0.05, "lies": False},
    "hummock": {"grow": tufts.hummock, "sway": 0.01, "lies": False},
    "stems": {"grow": tufts.stems, "sway": 0.05, "lies": False},
    "rosette": {"grow": forms.rosette, "sway": 0.03, "lies": False},
    "thicket": {"grow": forms.thicket, "sway": 0.015, "lies": False},
    "rocks": {"grow": stone.rocks, "sway": 0.0, "lies": True},
    "mound": {"grow": mounds.mound, "sway": 0.0, "lies": True},
    "log": {"grow": timber.logs, "sway": 0.0, "lies": True},
    **{name: painter for module in NORTH_AMERICA for name, painter in module.PAINTERS.items()},
}
