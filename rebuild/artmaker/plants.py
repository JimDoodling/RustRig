"""Every plant and thing the art maker paints, and how each is grown.

Sizes are real, in metres, taken from the usual grown size of the real plant. A kind names the painter that
makes it ("tree" for anything woody, "tussock", "hummock", "stems", "rosette", "thicket", "rocks", "mound",
"log"), the picture size it is painted at ("T" tall, "W" wide, "M" middling, "S" small), how many different
ones to paint, and the painter's own settings.

For a tree: height; bole, the share of it that is bare trunk; girth, the trunk's width at the ground; trunks,
how many stems rise from the ground (mallees and many shrubs have several); lean, wave and gnarl, how far
from straight it grows; up, whether limbs reach up (+) or sag (-); crown: its outline (see wood.CROWNS), how
wide (half its width as a share of the height), in how many clumps; bark and leaf colours run dark, middle,
sunlit."""

# ---- bark ----
WHITE_GUM = {"colours": [(150, 146, 138), (224, 220, 208), (252, 250, 242)], "marks": ("patch", [(200, 196, 184), (236, 230, 214), (186, 178, 166)], 0.5)}
MOTTLED_GUM = {"colours": [(110, 100, 92), (178, 166, 152), (228, 218, 202)], "marks": ("patch", [(196, 160, 130), (150, 130, 115), (232, 224, 210), (166, 120, 96)], 1.0)}
SALMON = {"colours": [(150, 96, 70), (214, 150, 112), (244, 196, 160)], "marks": ("patch", [(226, 168, 130), (190, 128, 96)], 0.5)}
TAN_SMOOTH = {"colours": [(120, 100, 80), (184, 162, 134), (226, 210, 184)], "marks": ("patch", [(160, 140, 116), (206, 186, 160)], 0.6)}
ROUGH_GREY = {"colours": [(60, 56, 52), (104, 98, 90), (150, 144, 134)], "marks": ("streak", [(48, 44, 42), (128, 122, 112)], 1.0)}
IRONBARK = {"colours": [(24, 22, 22), (50, 46, 44), (86, 80, 76)], "marks": ("streak", [(14, 12, 12), (70, 64, 60)], 1.2)}
STRINGY = {"colours": [(70, 52, 40), (120, 92, 70), (168, 138, 108)], "marks": ("streak", [(56, 40, 30), (150, 120, 92)], 1.3)}
JARRAH = {"colours": [(60, 40, 34), (104, 70, 56), (146, 106, 86)], "marks": ("streak", [(46, 30, 26), (128, 90, 72)], 1.3)}
PAPERBARK = {"colours": [(160, 150, 136), (226, 218, 204), (250, 246, 238)], "marks": ("streak", [(190, 170, 150), (255, 252, 246), (150, 136, 120)], 1.2)}
DARK_ACACIA = {"colours": [(38, 34, 32), (76, 68, 62), (114, 104, 94)], "marks": ("streak", [(28, 24, 22), (96, 88, 80)], 0.8)}
TESSELLATED = {"colours": [(66, 54, 46), (112, 94, 80), (150, 130, 112)], "marks": ("fleck", [(48, 40, 34), (134, 114, 98)], 1.5)}
CYPRESS_BARK = {"colours": [(50, 44, 40), (92, 82, 72), (130, 118, 104)], "marks": ("streak", [(38, 32, 30), (112, 100, 88)], 1.0)}
BOAB_BARK = {"colours": [(96, 88, 84), (152, 142, 134), (198, 188, 178)], "marks": ("fleck", [(120, 110, 104), (176, 166, 156)], 0.4)}
SNOW_GUM_BARK = {"colours": [(120, 116, 104), (198, 194, 178), (242, 238, 224)], "marks": ("streak", [(150, 150, 110), (176, 110, 84), (132, 128, 120), (226, 200, 160)], 1.4)}
KARRI_BARK = {"colours": [(140, 128, 112), (208, 194, 172), (242, 232, 214)], "marks": ("patch", [(214, 160, 110), (170, 160, 150), (236, 226, 206)], 0.9)}
RAINFOREST_BARK = {"colours": [(50, 48, 44), (94, 90, 82), (134, 130, 118)], "marks": ("fleck", [(150, 160, 130), (70, 66, 60), (120, 136, 110)], 1.0)}
MANGROVE_BARK = {"colours": [(52, 48, 44), (98, 92, 84), (142, 136, 124)], "marks": ("fleck", [(70, 64, 58), (120, 114, 104)], 0.6)}
DESERT_OAK_BARK = {"colours": [(30, 26, 24), (62, 54, 48), (96, 86, 78)], "marks": ("streak", [(18, 16, 14), (80, 70, 62)], 1.3)}
GREY_WOOD = {"colours": [(96, 92, 88), (156, 152, 146), (206, 202, 194)], "marks": ("streak", [(120, 116, 110), (70, 66, 62)], 0.9)}
SHRUB_WOOD = {"colours": [(60, 50, 42), (104, 90, 76), (146, 130, 112)]}
BLACK_TRUNK = [(14, 12, 12), (36, 32, 30), (66, 60, 56)]
PALM_TRUNK = [(76, 68, 60), (126, 116, 104), (170, 160, 146)]
FERN_TRUNK = [(40, 28, 20), (78, 56, 40), (112, 86, 62)]


def half_bark(rough: dict, smooth: dict, share: float) -> dict:
    """Rough bark on the lower trunk, smooth above: many gums keep a "stocking"."""
    return dict(smooth, stocking=[share, rough["colours"]])


# ---- leaves: dark, middle, sunlit ----
GUM_OLIVE = [(24, 36, 30), (74, 96, 62), (164, 176, 118)]
GUM_BLUE = [(34, 46, 44), (96, 114, 98), (176, 190, 160)]
GUM_BRIGHT = [(26, 42, 28), (80, 106, 62), (166, 184, 116)]
GUM_DARK = [(14, 30, 20), (46, 78, 46), (116, 146, 84)]
SILVER = [(56, 62, 54), (124, 132, 112), (196, 200, 176)]
BRIGALOW = [(60, 70, 66), (128, 142, 134), (202, 212, 202)]
OAK_NEEDLE = [(30, 36, 28), (84, 92, 66), (150, 154, 112)]
PINE_DARK = [(12, 30, 20), (36, 70, 42), (92, 124, 72)]
SALTBUSH = [(62, 74, 68), (118, 134, 122), (178, 190, 172)]
BLUEBUSH = [(72, 82, 82), (132, 146, 144), (194, 204, 198)]
RAINFOREST = [(8, 28, 14), (26, 74, 32), (96, 150, 62)]
WATTLE = [(20, 44, 22), (60, 104, 48), (140, 176, 84)]
HEATH = [(30, 40, 24), (84, 96, 54), (150, 156, 96)]
PAPERBARK_LEAF = [(26, 44, 30), (76, 108, 70), (150, 180, 120)]
MANGROVE = [(10, 36, 18), (34, 88, 40), (110, 160, 70)]
SNOW_GUM = [(30, 44, 38), (84, 108, 84), (170, 186, 146)]
BEECH = [(10, 26, 16), (30, 62, 34), (84, 122, 62)]
SPINIFEX = [(70, 84, 66), (130, 146, 104), (196, 200, 140)]
STRAW = [(120, 104, 60), (182, 164, 100), (226, 212, 150)]
GOLD_GRASS = [(130, 100, 50), (196, 164, 84), (236, 214, 140)]
RED_GRASS = [(104, 84, 50), (160, 128, 74), (206, 170, 110)]
GREEN_GRASS = [(40, 64, 30), (92, 128, 56), (160, 188, 92)]
SNOW_GRASS = [(64, 84, 52), (130, 150, 90), (196, 206, 140)]
BUTTON = [(90, 84, 44), (150, 140, 70), (200, 190, 110)]
FROND_GREEN = [(20, 42, 22), (58, 98, 48), (134, 164, 86)]
FROND_GREY = [(40, 60, 46), (92, 124, 92), (164, 188, 144)]
FROND_DEAD = [(84, 68, 48), (138, 116, 84), (182, 160, 122)]
GRASS_TREE = [(28, 48, 30), (74, 110, 60), (150, 180, 104)]

DRY_LEAF = (150, 110, 70)
NEW_RED = (170, 84, 60)


def gum(height, girth, bark, leaves, outline="tall", wide=0.3, bole=0.4, clumps=16, count=20000, **more):
    """A eucalypt: hanging sickle leaves in clumps at the ends of open limbs. On a tall tree a painted leaf
    stands for a spray of leaves, never longer than half a metre, and there are more of them to make up."""
    count = int(count * min(max(height / 22.0, 1.0), 2.0))
    spec = {
        "height": height, "bole": bole, "girth": girth, "lean": 0.04, "wave": 0.03, "gnarl": 0.16, "up": 0.12,
        "crown": {"shape": outline, "wide": wide, "clumps": clumps, "clump": 0.055, "points": 1500, "shell": 0.8, "from": 0.95},
        "bark": bark, "dense": 0.9, "dead": 0.3,
        "leaf": {"count": count, "long": min(max(0.2, height * 0.02), 0.5), "wide": min(max(0.05, height * 0.005), 0.13), "habit": "hang", "shape": "lance",
                 "spread": min(0.03, 0.55 / height), "colours": leaves, "odd": [(0.03, DRY_LEAF, "any")]},
    }
    for key, value in more.items():
        if key in ("crown", "leaf"):
            spec[key].update(value)
        else:
            spec[key] = value
    return spec


def bush(height, wide, leaves, wood=SHRUB_WOOD, stems=6, count=7000, leaf_long=None, shape="oval", habit="any", flowers=None, outline="dome", **more):
    """A shrub: several stems from the ground, leafy almost to it."""
    odd = [(0.02, DRY_LEAF, "any")]
    if flowers:
        odd.append((flowers[0], flowers[1], "sun"))
    spec = {
        "height": height, "bole": 0.04, "girth": 0.02 + height * 0.012, "trunks": stems, "stems_spread": 0.12, "splay": 0.5,
        "lean": 0.1, "wave": 0.05, "gnarl": 0.22, "up": 0.05, "step": 0.03, "flare": 0.0,
        "crown": {"shape": outline, "wide": wide, "clumps": 14, "clump": 0.1, "points": 900, "shell": 0.75, "from": 3.75},
        "bark": wood, "dense": 1.1, "dead": 0.2,
        "leaf": {"count": count, "long": leaf_long or max(0.04, height * 0.035), "wide": max(0.02, height * 0.016), "habit": habit, "shape": shape,
                 "spread": 0.05, "colours": leaves, "odd": odd},
    }
    for key, value in more.items():
        if key in ("crown", "leaf"):
            spec[key].update(value)
        else:
            spec[key] = value
    return spec


KINDS = {
    # ---- gums ----
    "river_red_gum": ("tree", "W", 4, gum(22, 1.7, MOTTLED_GUM, GUM_BRIGHT, "round", 0.46, 0.22, 22, 30000, lean=0.08, gnarl=0.2)),
    "ghost_gum": ("tree", "T", 4, gum(13, 0.6, WHITE_GUM, GUM_BRIGHT, "tall", 0.34, 0.38, 13, 15000, leaf={"droop": 0.03}, gnarl=0.2)),
    "coolabah": ("tree", "W", 4, gum(11, 0.9, half_bark(ROUGH_GREY, WHITE_GUM, 0.45), GUM_BLUE, "umbrella", 0.52, 0.3, 16, 16000, lean=0.14, gnarl=0.24, wave=0.07)),
    "bloodwood": ("tree", "W", 3, gum(9, 0.5, TESSELLATED, GUM_OLIVE, "round", 0.42, 0.34, 14, 15000, gnarl=0.2)),
    "box": ("tree", "T", 4, gum(16, 0.7, ROUGH_GREY, GUM_BLUE, "tall", 0.32, 0.4, 18, 20000)),
    "ironbark": ("tree", "T", 3, gum(20, 0.7, IRONBARK, GUM_BLUE, "tall", 0.27, 0.45, 16, 20000)),
    "stringybark": ("tree", "T", 4, gum(20, 0.6, STRINGY, GUM_OLIVE, "tall", 0.24, 0.48, 14, 18000, lean=0.02)),
    "woollybutt": ("tree", "T", 3, gum(15, 0.55, half_bark(STRINGY, WHITE_GUM, 0.5), GUM_OLIVE, "tall", 0.28, 0.42, 13, 16000)),
    "snow_gum": ("tree", "W", 4, gum(7, 0.5, SNOW_GUM_BARK, SNOW_GUM, "umbrella", 0.5, 0.3, 12, 12000, trunks=2, stems_spread=0.03, splay=0.3, lean=0.2, gnarl=0.3, wave=0.1)),
    "mountain_ash": ("tree", "T", 3, gum(60, 2.4, half_bark(STRINGY, KARRI_BARK, 0.12), GUM_DARK, "tall", 0.14, 0.5, 34, 30000, lean=0.01, wave=0.01, crown={"clump": 0.018, "shell": 0.6, "points": 2400}, step=0.009)),
    "karri": ("tree", "T", 3, gum(55, 2.2, KARRI_BARK, GUM_DARK, "tall", 0.16, 0.48, 36, 30000, lean=0.01, wave=0.01, crown={"clump": 0.02, "shell": 0.6, "points": 2400}, step=0.009)),
    "jarrah": ("tree", "T", 3, gum(24, 0.9, JARRAH, GUM_DARK, "tall", 0.26, 0.45, 16, 22000)),
    "marri": ("tree", "T", 3, gum(26, 1.0, TESSELLATED, GUM_DARK, "tall", 0.3, 0.4, 20, 24000, crown={"clump": 0.04})),
    "salmon_gum": ("tree", "T", 3, gum(18, 0.7, SALMON, GUM_DARK, "umbrella", 0.36, 0.52, 14, 18000, lean=0.03)),
    "wandoo": ("tree", "T", 3, gum(16, 0.6, WHITE_GUM, GUM_BLUE, "tall", 0.32, 0.42, 14, 15000)),
    "mallee": ("tree", "W", 4, gum(5.5, 0.14, TAN_SMOOTH, GUM_OLIVE, "umbrella", 0.6, 0.5, 12, 11000, trunks=5, stems_spread=0.1, splay=0.42, wave=0.08, lean=0.1, flare=0.0, step=0.02, burl=0.32)),
    "snappy_gum": ("tree", "W", 3, gum(5, 0.24, WHITE_GUM, GUM_BLUE, "umbrella", 0.52, 0.34, 9, 6500, lean=0.22, gnarl=0.32, wave=0.14, dense=0.7, dead=0.4)),
    "blue_gum": ("tree", "T", 3, gum(34, 1.3, half_bark(ROUGH_GREY, KARRI_BARK, 0.1), GUM_BLUE, "tall", 0.2, 0.48, 28, 28000, lean=0.02, crown={"clump": 0.028}, step=0.011)),
    # ---- acacias and other dry-country trees ----
    "mulga": ("tree", "W", 4, gum(6, 0.22, DARK_ACACIA, SILVER, "vee", 0.5, 0.25, 13, 11000, trunks=3, stems_spread=0.03, splay=0.3, up=0.3, gnarl=0.14, dead=0.7, flare=0.0,
                              leaf={"habit": "up", "long": 0.16, "wide": 0.028, "odd": None})),
    "gidgee": ("tree", "W", 3, gum(7, 0.35, DARK_ACACIA, [(40, 50, 44), (96, 110, 96), (166, 178, 158)], "umbrella", 0.55, 0.3, 14, 15000, gnarl=0.2, dense=1.3, leaf={"habit": "any", "long": 0.14, "wide": 0.03, "odd": None})),
    "myall": ("tree", "W", 3, gum(6, 0.4, DARK_ACACIA, BRIGALOW, "umbrella", 0.62, 0.3, 14, 15000, gnarl=0.22, up=-0.05, dense=1.2, leaf={"habit": "hang", "long": 0.14, "wide": 0.022, "droop": 0.03, "odd": None})),
    "brigalow": ("tree", "T", 3, gum(14, 0.35, DARK_ACACIA, BRIGALOW, "tall", 0.28, 0.4, 16, 17000, dense=1.2, leaf={"habit": "hang", "long": 0.18, "wide": 0.035, "odd": None})),
    "desert_oak": ("tree", "T", 3, gum(13, 0.6, DESERT_OAK_BARK, OAK_NEEDLE, "tall", 0.3, 0.35, 16, 17000, up=-0.04, dense=1.1,
                                    leaf={"shape": "needle", "habit": "hang", "long": 0.5, "wide": 0.018, "droop": 0.04, "odd": None})),
    "desert_oak_young": ("tree", "T", 2, gum(5, 0.12, DESERT_OAK_BARK, OAK_NEEDLE, "column", 0.08, 0.1, 14, 6000, lean=0.01, wave=0.01, dense=1.3, flare=0.0,
                                          leaf={"shape": "needle", "habit": "hang", "long": 0.3, "wide": 0.016, "droop": 0.015, "odd": None})),
    "she_oak": ("tree", "T", 3, gum(12, 0.4, ROUGH_GREY, OAK_NEEDLE, "tall", 0.22, 0.3, 16, 17000, up=0.2, dense=1.0,
                                 leaf={"shape": "needle", "habit": "hang", "long": 0.3, "wide": 0.014, "droop": 0.02, "odd": None})),
    "cypress_pine": ("tree", "T", 4, gum(13, 0.4, CYPRESS_BARK, PINE_DARK, "cone", 0.17, 0.12, 30, 30000, lean=0.01, wave=0.01, up=0.4, gnarl=0.08, dense=1.6, dead=0.05,
                                      leaf={"shape": "needle", "habit": "up", "long": 0.22, "wide": 0.03, "spread": 0.018, "odd": None})),
    "boab": ("tree", "W", 3, gum(10, 2.2, BOAB_BARK, GUM_BRIGHT, "round", 0.5, 0.36, 10, 7000, bottle=[0.55, 0.4], gnarl=0.2, up=0.1, pipe=2.0, flare=0.0, dead=0.0, dense=0.6,
                              leaf={"shape": "oval", "habit": "any", "long": 0.16, "wide": 0.09, "odd": None})),
    "boab_bare": ("tree", "W", 2, gum(10, 2.2, BOAB_BARK, GUM_BRIGHT, "round", 0.5, 0.36, 10, 0, bottle=[0.55, 0.4], gnarl=0.2, up=0.1, pipe=2.0, flare=0.0)),
    "bottle_tree": ("tree", "W", 3, gum(11, 1.3, ROUGH_GREY, GUM_DARK, "round", 0.4, 0.5, 14, 18000, bottle=[1.0, 0.45], pipe=2.1, dense=1.4, dead=0.0,
                                     leaf={"shape": "lance", "habit": "any", "long": 0.14, "wide": 0.04, "odd": None})),
    "kurrajong": ("tree", "W", 2, gum(9, 0.6, ROUGH_GREY, GUM_BRIGHT, "round", 0.42, 0.3, 14, 20000, dense=1.5, dead=0.0, leaf={"shape": "oval", "habit": "any", "long": 0.12, "wide": 0.07, "odd": None})),
    # ---- wet-country trees ----
    "paperbark": ("tree", "T", 4, gum(11, 0.5, PAPERBARK, PAPERBARK_LEAF, "tall", 0.3, 0.3, 14, 17000, lean=0.08, wave=0.06, up=-0.05, leaf={"long": 0.16, "wide": 0.03, "droop": 0.04})),
    "mangrove": ("tree", "W", 4, gum(5, 0.2, MANGROVE_BARK, MANGROVE, "dome", 0.7, 0.3, 14, 16000, trunks=2, stems_spread=0.05, dense=1.6, dead=0.0, flare=0.0, props=9,
                                  leaf={"shape": "oval", "habit": "any", "long": 0.12, "wide": 0.06, "odd": None})),
    "rainforest_tree": ("tree", "W", 4, gum(28, 1.2, RAINFOREST_BARK, RAINFOREST, "umbrella", 0.42, 0.4, 30, 26000, flare=0.8, crown={"clump": 0.035}, step=0.011, dense=1.7, dead=0.0, up=0.2,
                                         leaf={"shape": "oval", "habit": "any", "long": 0.5, "wide": 0.26, "odd": [(0.02, (150, 60, 40), "sun")]})),
    "myrtle_beech": ("tree", "T", 3, gum(26, 1.0, RAINFOREST_BARK, BEECH, "tall", 0.26, 0.3, 22, 30000, dense=1.7, dead=0.05, up=0.15,
                                      leaf={"shape": "oval", "habit": "any", "long": 0.22, "wide": 0.14, "odd": [(0.03, (150, 90, 50), "sun")]})),
    "pencil_pine": ("tree", "T", 2, gum(9, 0.5, CYPRESS_BARK, [(22, 40, 26), (58, 90, 52), (124, 150, 88)], "column", 0.15, 0.16, 20, 22000, lean=0.03, up=0.15, gnarl=0.14, dense=1.5, dead=0.15,
                                     leaf={"shape": "needle", "habit": "out", "long": 0.2, "wide": 0.04, "spread": 0.02, "odd": None})),
    # ---- small trees ----
    "banksia": ("tree", "W", 3, gum(5.5, 0.35, TESSELLATED, [(20, 36, 24), (58, 88, 52), (130, 150, 96)], "round", 0.46, 0.28, 12, 12000, lean=0.15, gnarl=0.3, wave=0.1, dense=1.2,
                                 leaf={"shape": "strap", "habit": "out", "long": 0.22, "wide": 0.04, "odd": [(0.03, (226, 176, 60), "sun"), (0.012, (96, 74, 56), "any")]})),
    "wattle": ("tree", "W", 3, gum(5, 0.16, SHRUB_WOOD, WATTLE, "round", 0.5, 0.25, 12, 13000, trunks=2, stems_spread=0.03, dense=1.2, flare=0.0,
                                leaf={"shape": "lance", "habit": "any", "long": 0.13, "wide": 0.03, "odd": [(0.2, (236, 198, 44), "sun")]})),
    "tea_tree": ("tree", "W", 3, gum(4.5, 0.25, PAPERBARK, HEATH, "umbrella", 0.6, 0.3, 12, 15000, lean=0.3, gnarl=0.3, wave=0.12, dense=1.5,
                                  leaf={"shape": "oval", "habit": "any", "long": 0.07, "wide": 0.03, "odd": [(0.03, (240, 240, 232), "sun")]})),
    "dead_tree": ("tree", "T", 3, gum(8, 0.4, GREY_WOOD, GUM_OLIVE, "tall", 0.32, 0.4, 10, 0, gnarl=0.24)),
    "dead_mulga": ("tree", "W", 3, gum(4, 0.18, GREY_WOOD, SILVER, "vee", 0.5, 0.25, 11, 0, trunks=3, stems_spread=0.03, splay=0.3, up=0.3, gnarl=0.16, flare=0.0)),
    # ---- shrubs ----
    "saltbush": ("tree", "M", 4, bush(0.6, 0.7, SALTBUSH, count=5000, stems=7)),
    "bluebush": ("tree", "M", 4, bush(0.7, 0.7, BLUEBUSH, count=5000, stems=7)),
    "emu_bush": ("tree", "M", 3, bush(1.6, 0.5, HEATH, count=4500, shape="lance", flowers=(0.05, (200, 60, 70)), dense=0.8)),
    "senna": ("tree", "M", 3, bush(1.3, 0.6, [(50, 62, 48), (112, 128, 96), (180, 190, 150)], count=5500, flowers=(0.14, (240, 208, 50)))),
    "witchetty": ("tree", "M", 3, bush(2.8, 0.55, SILVER, wood=DARK_ACACIA, stems=5, count=6000, shape="lance", habit="up", outline="vee", leaf_long=0.12)),
    "heath": ("tree", "M", 4, bush(0.9, 0.65, HEATH, count=6500, stems=8, flowers=(0.1, (240, 236, 226)))),
    "heath_pink": ("tree", "M", 2, bush(0.8, 0.65, HEATH, count=6500, stems=8, flowers=(0.16, (226, 120, 150)))),
    "heath_yellow": ("tree", "M", 2, bush(1.1, 0.6, WATTLE, count=6500, stems=8, flowers=(0.2, (240, 204, 50)))),
    "grevillea": ("tree", "M", 3, bush(2.2, 0.5, OAK_NEEDLE, count=5500, shape="needle", habit="up", leaf_long=0.14, flowers=(0.05, (236, 130, 40)), leaf={"wide": 0.012})),
    "melaleuca_scrub": ("tree", "M", 3, bush(2.4, 0.45, PAPERBARK_LEAF, wood=PAPERBARK, stems=4, count=7000, shape="lance", leaf_long=0.07)),
    "hop_bush": ("tree", "M", 3, bush(2.0, 0.5, GUM_BRIGHT, count=6000, shape="lance", habit="up", leaf_long=0.09, flowers=(0.06, (180, 70, 60)))),
    # ---- crowns of fronds ----
    "grass_tree": ("rosette", "M", 4, {"trunk": 1.1, "girth": 0.3, "bark": BLACK_TRUNK, "lean": 0.12, "bend": 0.06,
                                       "crown": {"fronds": 420, "long": 0.95, "kind": "strap", "colours": GRASS_TREE, "spread": 2.3, "droop": 0.5, "wide": 0.012},
                                       "spike": [0.6, 1.6, 0.07, (86, 62, 40)]}),
    "pandanus": ("rosette", "M", 4, {"trunk": 3.2, "girth": 0.18, "bark": PALM_TRUNK, "lean": 0.15, "bend": 0.08, "rings": 0.12, "arms": 3, "props": 7,
                                     "crown": {"fronds": 46, "long": 1.3, "kind": "strap", "colours": FROND_GREEN, "spread": 2.0, "droop": 1.1, "wide": 0.07}}),
    "sand_palm": ("rosette", "M", 3, {"trunk": 1.4, "girth": 0.1, "bark": PALM_TRUNK, "lean": 0.08, "bend": 0.04, "rings": 0.08, "taper": 0.85,
                                      "crown": {"fronds": 12, "long": 1.0, "kind": "fan", "colours": FROND_GREY, "spread": 1.7, "droop": 0.4, "wide": 0.03, "skirt": [3, FROND_DEAD]}}),
    "fan_palm": ("rosette", "T", 3, {"trunk": 9.0, "girth": 0.3, "bark": PALM_TRUNK, "lean": 0.05, "bend": 0.04, "rings": 0.14, "taper": 0.75,
                                     "crown": {"fronds": 30, "long": 2.2, "kind": "fan", "colours": FROND_GREY, "spread": 1.9, "droop": 0.5, "wide": 0.05, "skirt": [9, FROND_DEAD]}}),
    "cycad": ("rosette", "M", 3, {"trunk": 0.9, "girth": 0.32, "bark": BLACK_TRUNK, "lean": 0.08, "rings": 0.06,
                                  "crown": {"fronds": 22, "long": 1.4, "kind": "pinnate", "colours": FROND_GREEN, "spread": 1.5, "droop": 0.55, "wide": 0.018}}),
    "tree_fern": ("rosette", "M", 3, {"trunk": 2.6, "girth": 0.3, "bark": FERN_TRUNK, "lean": 0.08, "bend": 0.03, "taper": 0.9,
                                      "crown": {"fronds": 20, "long": 2.2, "kind": "pinnate", "colours": [(18, 46, 22), (52, 104, 48), (126, 170, 86)], "spread": 1.6, "droop": 0.8, "wide": 0.03, "skirt": [6, FROND_DEAD]}}),
    # ---- thickets ----
    "blackberry": ("thicket", "M", 4, {"height": 1.9, "wide": 1.1, "canes": 55, "cane": [(60, 30, 34), (116, 58, 56), (150, 96, 80)], "cane_wide": 0.02,
                                       "leaves": {"count": 60, "size": 0.07, "spread": 0.1, "colours": [(12, 34, 16), (36, 84, 36), (100, 150, 66)], "odd": (0.03, (40, 20, 50))}}),
    "lantana": ("thicket", "M", 3, {"height": 2.0, "wide": 1.2, "canes": 50, "cane": [(60, 50, 40), (110, 96, 76), (150, 136, 110)], "cane_wide": 0.016,
                                    "leaves": {"count": 55, "size": 0.06, "spread": 0.1, "colours": [(20, 44, 20), (56, 104, 44), (120, 170, 76)], "odd": (0.07, (236, 120, 150))}}),
    "lignum": ("thicket", "M", 3, {"height": 1.6, "wide": 1.0, "canes": 390, "cane": [(60, 76, 60), (116, 136, 108), (170, 186, 150)], "cane_wide": 0.028}),
    # ---- grasses and ground plants ----
    "spinifex": ("hummock", "S", 6, {"height": 0.45, "wide": 1.5, "needles": 1500, "colours": SPINIFEX, "dry_share": 0.3, "stalks": [10, 0.6, (224, 204, 140)]}),
    "spinifex_ring": ("hummock", "M", 3, {"height": 0.5, "wide": 3.0, "needles": 2600, "lumps": 9, "ring": 0.6, "colours": SPINIFEX, "dry_share": 0.45, "stalks": [14, 0.6, (224, 204, 140)]}),
    "spinifex_green": ("hummock", "S", 3, {"height": 0.4, "wide": 1.4, "needles": 1500, "colours": [(50, 84, 56), (104, 150, 90), (176, 206, 130)], "dry_share": 0.12, "stalks": [12, 0.7, (214, 204, 150)]}),
    "mitchell_grass": ("tussock", "S", 5, {"height": 0.6, "blades": 240, "colours": STRAW, "dry_share": 0.5, "foot": 0.22, "splay": 0.6, "wide": 0.01, "heads": [0.2, (220, 204, 150), 0.1, 0.014]}),
    "dry_grass": ("tussock", "S", 7, {"height": 0.35, "blades": 170, "colours": STRAW, "dry_share": 0.6, "foot": 0.2, "splay": 0.75, "wide": 0.008, "heads": [0.3, (232, 220, 176), 0.07, 0.012]}),
    "kangaroo_grass": ("tussock", "S", 5, {"height": 0.9, "blades": 220, "colours": RED_GRASS, "dry_share": 0.3, "foot": 0.14, "splay": 0.5, "wide": 0.009, "heads": [0.35, (150, 78, 48), 0.12, 0.016]}),
    "green_tussock": ("tussock", "S", 5, {"height": 0.5, "blades": 260, "colours": GREEN_GRASS, "dry_share": 0.12, "foot": 0.2, "splay": 0.7, "wide": 0.01, "droop": 0.8}),
    "snow_grass": ("tussock", "S", 6, {"height": 0.4, "blades": 300, "colours": SNOW_GRASS, "dry_share": 0.3, "foot": 0.26, "splay": 0.9, "wide": 0.007, "droop": 1.0}),
    "buttongrass": ("tussock", "S", 4, {"height": 0.7, "blades": 260, "colours": BUTTON, "dry_share": 0.3, "foot": 0.24, "splay": 0.8, "wide": 0.008, "droop": 0.9, "heads": [0.08, (70, 56, 36), 0.03, 0.03]}),
    "speargrass": ("tussock", "M", 4, {"height": 2.3, "blades": 150, "colours": GOLD_GRASS, "dry_share": 0.5, "foot": 0.07, "splay": 0.28, "wide": 0.014, "droop": 0.35, "heads": [0.6, (190, 130, 70), 0.3, 0.02]}),
    "cane_grass": ("tussock", "M", 3, {"height": 1.5, "blades": 260, "colours": [(96, 110, 80), (150, 164, 116), (206, 212, 160)], "dry_share": 0.35, "foot": 0.3, "splay": 0.6, "wide": 0.012, "droop": 0.3}),
    "reeds": ("stems", "M", 3, {"height": 2.2, "stems": 110, "spread": 0.45, "colours": [(30, 60, 30), (76, 124, 56), (150, 186, 96)], "wide": 0.03, "droop": 0.35, "top": [0.4, (96, 62, 36), 0.22, 0.04]}),
    "bracken": ("rosette", "S", 6, {"trunk": 0.0, "crown": {"fronds": 11, "long": 0.95, "kind": "pinnate", "colours": [(30, 50, 24), (72, 104, 50), (138, 164, 84)], "spread": 1.25, "droop": 0.7, "wide": 0.022}}),
    "samphire": ("stems", "S", 4, {"height": 0.32, "stems": 150, "spread": 1.3, "colours": [(84, 50, 44), (140, 96, 70), (150, 160, 96)], "wide": 0.024, "lean": 0.35, "splay": 0.6, "droop": 0.3, "side": [3, 0.12, 0.024, None, 0.7]}),
    "everlasting": ("stems", "S", 4, {"height": 0.35, "stems": 70, "spread": 0.8, "colours": [(60, 80, 50), (120, 146, 90), (176, 196, 130)], "wide": 0.014, "lean": 0.25, "splay": 0.4, "top": [0.9, (250, 236, 120), 0.035, 0.065]}),
    "everlasting_pink": ("stems", "S", 3, {"height": 0.35, "stems": 70, "spread": 0.8, "colours": [(60, 80, 50), (120, 146, 90), (176, 196, 130)], "wide": 0.014, "lean": 0.25, "splay": 0.4, "top": [0.9, (240, 150, 190), 0.035, 0.065]}),
    "mulla_mulla": ("stems", "S", 3, {"height": 0.5, "stems": 40, "spread": 0.55, "colours": [(70, 90, 70), (130, 150, 120), (186, 200, 170)], "wide": 0.016, "lean": 0.25, "splay": 0.4, "side": [2, 0.1, 0.03, None, 0.8], "top": [0.85, (216, 150, 196), 0.12, 0.06]}),
    "wheat": ("stems", "S", 5, {"height": 0.8, "stems": 420, "spread": 1.5, "colours": [(150, 126, 60), (206, 180, 96), (240, 222, 150)], "wide": 0.012, "lean": 0.1, "splay": 0.05, "top": [0.9, (226, 196, 110), 0.09, 0.024]}),
    "sugar_cane": ("stems", "M", 3, {"height": 3.2, "stems": 46, "spread": 0.4, "colours": [(40, 70, 34), (96, 140, 62), (170, 200, 104)], "wide": 0.045, "lean": 0.06, "splay": 0.12, "droop": 0.5,
                                     "side": [7, 1.3, 0.06, None, 0.55]}),
    "pasture": ("tussock", "S", 6, {"height": 0.25, "blades": 320, "colours": GREEN_GRASS, "dry_share": 0.2, "foot": 0.9, "splay": 0.5, "wide": 0.007, "droop": 0.7, "ruffle": 0.4}),
    # ---- stone (stone.py): size is about half the width of the main rock, metres; look is what its material is told ----
    "granite_boulder": ("rocks", "M", 14, {"size": 0.8, "forms": ["whaleback", "slab", "split", "spalled", "cluster", "pair", "corestones"], "look": {"lichen": 0.35, "streaks": 0.45}}),
    "granite_tor": ("rocks", "M", 8, {"size": 2.6, "forms": ["marbles", "heap", "dome", "giant"], "look": {"lichen": 0.3, "streaks": 0.7}}),
    "granite_pink_boulder": ("rocks", "M", 14, {"size": 0.85, "forms": ["whaleback", "slab", "split", "spalled", "cluster", "pair", "corestones"], "look": {"pink": 0.8, "lichen": 0.2, "streaks": 0.9}}),
    "granite_pink_tor": ("rocks", "M", 8, {"size": 2.6, "forms": ["marbles", "heap", "dome", "giant"], "look": {"pink": 0.8, "lichen": 0.15, "streaks": 0.9}}),
    "granite_red_boulder": ("rocks", "M", 8, {"size": 1.0, "forms": ["pair", "slab", "split", "heap"], "look": {"rust": 0.85, "lichen": 0.0, "streaks": 0.5}}),
    "granite_red_stack": ("rocks", "W", 8, {"size": 3.3, "forms": ["stacked", "balanced", "stacked", "stacked"], "look": {"rust": 0.8, "lichen": 0.0, "streaks": 1.0}}),
    "granite_red_tor": ("rocks", "M", 8, {"size": 2.4, "forms": ["marbles", "heap", "giant", "dome"], "look": {"rust": 0.8, "lichen": 0.0, "streaks": 0.9}}),
    "granite_stack": ("rocks", "W", 4, {"size": 3.0, "forms": ["stacked", "balanced", "stacked", "stacked"], "look": {"lichen": 0.3, "streaks": 0.8}}),
    "granite_sheet": ("rocks", "M", 4, {"size": 1.3, "forms": ["sheet"], "look": {"pink": 0.25, "lichen": 0.25, "streaks": 0.9}}),
    "granite_mossy": ("rocks", "M", 8, {"size": 0.8, "forms": ["whaleback", "pair", "corestones", "slab"], "look": {"lichen": 0.3, "streaks": 0.6, "moss": 0.5, "tone": 0.86}}),
    "sandstone_rock": ("rocks", "M", 8, {"size": 0.6, "forms": ["tabular", "fallen slab", "undercut", "lump"], "look": {}}),
    "sandstone_ledge": ("rocks", "M", 10, {"size": 1.5, "forms": ["ledge", "long ledge", "tilted", "overhang", "scree"], "look": {}}),
    "sandstone_red_rock": ("rocks", "M", 8, {"size": 0.6, "forms": ["tabular", "fallen slab", "undercut", "lump"], "look": {"red": 1.0, "skin": 0.25}}),
    "sandstone_red_ledge": ("rocks", "M", 8, {"size": 1.5, "forms": ["ledge", "tilted", "long ledge", "scree"], "look": {"red": 1.0, "skin": 0.3}}),
    "sandstone_buff_rock": ("rocks", "M", 8, {"size": 0.6, "forms": ["tabular", "fallen slab", "undercut", "lump"], "look": {"pale": 1.0, "skin": 0.75}}),
    "sandstone_buff_ledge": ("rocks", "M", 8, {"size": 1.4, "forms": ["ledge", "overhang", "long ledge", "scree"], "look": {"pale": 1.0, "skin": 0.8}}),
    "limestone_pavement": ("rocks", "M", 6, {"size": 0.7, "forms": ["pavement"], "look": {"calcrete": 0.3}}),
    "limestone_karren": ("rocks", "M", 6, {"size": 0.8, "forms": ["karren"], "look": {}}),
    "limestone_floaters": ("rocks", "M", 6, {"size": 0.28, "forms": ["floaters"], "stuff": "limestone", "look": {}}),
    "calcrete_rubble": ("rocks", "M", 6, {"size": 0.1, "forms": ["strewn"], "stuff": "limestone", "count": 26, "across": 2.2, "deep": 0.9, "square": 1.3, "flat": 0.7, "big": (0, 3), "look": {"calcrete": 1.0}}),
    "laterite_block": ("rocks", "M", 8, {"size": 0.5, "forms": ["cap blocks"], "look": {}}),
    "laterite_gravel": ("rocks", "M", 4, {"size": 0.06, "forms": ["strewn"], "stuff": "ironstone", "count": 90, "across": 2.4, "deep": 1.0, "square": 1.2, "flat": 0.75, "big": (0, 3), "look": {}}),
    "breakaway": ("rocks", "W", 6, {"size": 1.8, "forms": ["breakaway"], "look": {}}),
    "banded_iron": ("rocks", "M", 6, {"size": 1.2, "forms": ["plates"], "look": {}}),
    "basalt_rock": ("rocks", "M", 8, {"size": 0.34, "forms": ["basalt floaters"], "look": {"lichen": 0.7}}),
    "basalt_heap": ("rocks", "M", 6, {"size": 0.85, "forms": ["basalt heap"], "look": {"lichen": 0.6}}),
    "gibber": ("rocks", "M", 8, {"size": 0.07, "forms": ["strewn"], "stuff": "varnished", "count": 620, "across": 6.0, "deep": 2.6, "flat": 0.4, "square": 1.15, "vary": {"purple": (0.1, 0.7), "odd": (0.0, 1.0)}, "look": {}, "foot": 0.0, "shadow": 0.25}),
    "gibber_purple": ("rocks", "M", 6, {"size": 0.07, "forms": ["strewn"], "stuff": "varnished", "count": 620, "across": 6.0, "deep": 2.6, "flat": 0.4, "square": 1.25, "vary": {"purple": (0.75, 1.0), "odd": (0.0, 0.9)}, "look": {}, "foot": 0.0, "shadow": 0.25}),
    "quartz_blow": ("rocks", "M", 4, {"size": 0.4, "forms": ["blow"], "look": {}}),
    "river_cobbles": ("rocks", "M", 6, {"size": 0.11, "forms": ["strewn"], "stuff": "cobble", "count": 70, "across": 2.6, "deep": 1.2, "flat": 0.6, "big": (0, 3), "vary": {"hue": (0.0, 1.0)}, "look": {}}),
    # ---- termite mounds (mounds.py): height is that of a big one, metres; look says the soil's colour ----
    "termite_cathedral": ("mound", "M", 12, {"height": 4.2, "forms": ["spire", "castle", "twin", "leaning", "veteran", "young"], "look": {}}),
    "termite_cathedral_red": ("mound", "M", 12, {"height": 4.0, "forms": ["spire", "castle", "twin", "leaning", "veteran", "young"], "look": {"red": 1.0}}),
    "termite_grey": ("mound", "M", 8, {"height": 2.6, "forms": ["castle", "veteran", "young", "twin"], "look": {"grey": 0.8}}),
    "termite_magnetic": ("mound", "M", 8, {"height": 3.2, "forms": ["magnetic"], "look": {}}),
    "termite_small": ("mound", "M", 10, {"height": 0.6, "forms": ["pavement", "dome", "cone", "pillar", "cone"], "look": {"red": 0.85}}),
    "termite_cone": ("mound", "M", 6, {"height": 0.6, "forms": ["cone", "cone", "dome"], "look": {"grey": 0.45}}),
    "termite_dome": ("mound", "M", 6, {"height": 0.75, "forms": ["dome", "dome", "pillar"], "look": {"dark": 0.85}}),
    "termite_spinifex": ("mound", "M", 8, {"height": 2.1, "forms": ["dome", "veteran", "dome", "young"], "look": {"red": 0.9}}),
    # ---- fallen timber (timber.py): look is what the wood is told (see timber.wood) ----
    "log_wet": ("log", "W", 14, {"forms": ["giant", "pipe", "root plate", "stump", "end on", "away", "nurse"], "girth": 0.75, "look": {"wet": 0.45, "moss": 0.55, "warm": 0.3, "tone": 0.9}}),
    "log_dry": ("log", "M", 20, {"forms": ["grey hollow", "end on", "crown limb", "billets", "stag", "away", "fresh fall", "whole tree", "burnt out", "half buried"], "girth": 0.3, "look": {}}),
    "log_arid": ("log", "M", 10, {"forms": ["dead tree", "twisted", "sticks", "away", "mallee root"], "girth": 0.11, "look": {"dark": 0.85}}),
    "log_river": ("log", "W", 6, {"forms": ["snag", "raft", "elbow"], "look": {"warm": 0.15}}),
    "log_savanna": ("log", "M", 8, {"forms": ["piped", "end on", "billets", "crown limb"], "girth": 0.17, "look": {"warm": 0.1, "tone": 0.95}}),
}
