"""How each painted tree and shrub keeps its leaves through the year (its leaf habit), and the colour its leaves
turn before they fall. Read by make_flora_art.py, which writes both into each pack's sprites.json for the game
(scripts/world/flora_art.gd, shaders/scatter.gdshader), and paints a bare twin of every leafy picture of a kind
that loses its leaves: the same tree with its leaves left off, so the game can thin the leaves away to the
branches. Set from what each kind really is (the species named beside it in its painter's module), not from its
painter.

Habits:
  deciduous   the temperate broadleaves: green in summer, coloured in autumn, bare in winter, fresh in spring,
              by the place's frosts and day length (latitude and height; the game's Seasons.leaves)
  larch       deciduous conifers (larches, tamarack, bald cypress): the same calendar, needles going gold
  dry         dry-season deciduous: bare in the dry season, in leaf in the rains (teak, baobab, ipe, mopane...)
  semi        semi-deciduous: thins out in the dry season or the cold but is never bare (sal, peepal, neem...)
  reverse     Faidherbia albida only: bare in the rains, in leaf in the dry season
  evergreen   everything not named here: keeps its leaves all year (pines, spruces, eucalypts, holm oak, palms...)

The autumn colour is a family; AUTUMN gives each its middle tone (the game keeps the painted light and shade and
moves the leaves' colour toward it).
"""

# the middle tone of each family of autumn colour (r, g, b)
AUTUMN = {
    "red": (190, 46, 28),          # maples, sumac, rowan, wild cherry, dwarf birch, bilberry, lenga
    "red_orange": (214, 86, 26),   # sugar maple, red oaks of the east, Chinese tallow
    "yellow": (226, 184, 46),      # birches, aspens, poplars, hornbeam, limes, tulip tree, willows
    "gold": (212, 146, 36),        # larches and tamarack
    "copper": (182, 92, 34),       # beeches, zelkova, bald cypress
    "russet": (146, 86, 38),       # oaks
    "yellow_brown": (170, 140, 62),  # ash, alders, elder, sycamore, chestnut, blackthorn, hazel
    "dry": (160, 134, 78),         # dry-season fall: leaves dull and brown before they drop
}

# kind: (habit, autumn colour family). Every painted tree and shrub not named here is evergreen.
HABITS = {
    # ---- Europe (eu_trees, eu_shrubs) ----
    "pedunculate_oak": ("deciduous", "russet"),      # Quercus robur
    "sessile_oak": ("deciduous", "russet"),          # Quercus petraea
    "beech": ("deciduous", "copper"),                # Fagus sylvatica
    "hornbeam": ("deciduous", "yellow"),             # Carpinus betulus
    "small_leaved_lime": ("deciduous", "yellow"),    # Tilia cordata
    "ash": ("deciduous", "yellow_brown"),            # Fraxinus excelsior: drops its leaves still half green
    "sycamore": ("deciduous", "yellow_brown"),       # Acer pseudoplatanus
    "field_maple": ("deciduous", "yellow"),          # Acer campestre: butter yellow
    "sweet_chestnut": ("deciduous", "yellow_brown"), # Castanea sativa
    "silver_birch": ("deciduous", "yellow"),         # Betula pendula
    "mountain_birch": ("deciduous", "yellow"),       # Betula pubescens (czerepanovii)
    "aspen": ("deciduous", "yellow"),                # Populus tremula
    "rowan": ("deciduous", "red"),                   # Sorbus aucuparia
    "black_poplar": ("deciduous", "yellow"),         # Populus nigra hybrids
    "lombardy_poplar": ("deciduous", "yellow"),      # Populus nigra 'Italica'
    "black_alder": ("deciduous", "yellow_brown"),    # Alnus glutinosa: falls green-brown
    "robinia": ("deciduous", "yellow"),              # Robinia pseudoacacia
    "russian_olive": ("deciduous", "yellow_brown"),  # Elaeagnus angustifolia
    "wild_apple": ("deciduous", "yellow"),           # Malus sylvestris
    "almond": ("deciduous", "yellow_brown"),         # Prunus dulcis
    "wild_cherry": ("deciduous", "red"),             # Prunus avium
    "european_larch": ("larch", "gold"),             # Larix decidua
    "blackthorn": ("deciduous", "yellow_brown"),     # Prunus spinosa
    "dog_rose": ("deciduous", "yellow"),             # Rosa canina
    "elder": ("deciduous", "yellow_brown"),          # Sambucus nigra
    "hazel": ("deciduous", "yellow"),                # Corylus avellana
    "hawthorn": ("deciduous", "russet"),             # Crataegus monogyna
    "sea_buckthorn": ("deciduous", "yellow_brown"),  # Hippophae rhamnoides
    "bilberry": ("deciduous", "red"),                # Vaccinium myrtillus
    "creeping_willow": ("deciduous", "yellow"),      # Salix repens
    "caragana": ("deciduous", "yellow"),             # Caragana arborescens / pygmaea
    "wormwood": ("semi", "dry"),                     # Artemisia: grey woody base, dead stems over winter
    # ---- North America (na_broadleaf, na_conifers, na_ground) ----
    "sugar_maple": ("deciduous", "red_orange"),      # Acer saccharum
    "eastern_oak": ("deciduous", "red_orange"),      # the eastern red and white oaks
    "california_oak": ("deciduous", "yellow_brown"), # valley oak, Quercus lobata
    "cottonwood": ("deciduous", "yellow"),           # Populus deltoides / fremontii
    "paper_birch": ("deciduous", "yellow"),          # Betula papyrifera
    "quaking_aspen": ("deciduous", "yellow"),        # Populus tremuloides
    "red_alder": ("deciduous", "yellow_brown"),      # Alnus rubra: falls green
    "river_willow": ("deciduous", "yellow"),         # Salix nigra / exigua
    "tulip_poplar": ("deciduous", "yellow"),         # Liriodendron tulipifera
    "mesquite": ("deciduous", "yellow_brown"),       # Prosopis glandulosa: bare in winter
    "palo_verde": ("dry", "dry"),                    # Parkinsonia: drops its leaves in drought (green bark)
    "ceiba": ("dry", "dry"),                         # Ceiba pentandra: bare in the dry season
    "mexican_oak": ("semi", "russet"),               # encinos: many shed briefly in the dry spring
    "tamarack": ("larch", "gold"),                   # Larix laricina
    "bald_cypress": ("larch", "copper"),             # Taxodium distichum: rusty orange
    "dwarf_birch": ("deciduous", "red"),             # Betula nana / glandulosa
    "arctic_willow": ("deciduous", "yellow"),        # Salix arctica
    "alder_thicket": ("deciduous", "yellow_brown"),  # Alnus viridis
    "blueberry_heath": ("deciduous", "red"),         # lowbush blueberry: the barrens go crimson
    "brittlebush": ("dry", "dry"),                   # Encelia farinosa: drought-deciduous
    # ---- Japan and East Asia (jp_broadleaf, jp_conifers, na_broadleaf's Asian kinds) ----
    "japanese_maple": ("deciduous", "red"),          # Acer palmatum
    "mountain_cherry": ("deciduous", "red"),         # Prunus jamasakura
    "japanese_beech": ("deciduous", "copper"),       # Fagus crenata
    "konara_oak": ("deciduous", "russet"),           # Quercus serrata
    "mongolian_oak": ("deciduous", "russet"),        # Quercus mongolica (mizunara)
    "zelkova": ("deciduous", "copper"),              # Zelkova serrata
    "ermans_birch": ("deciduous", "yellow"),         # Betula ermanii
    "japanese_alder": ("deciduous", "yellow_brown"), # Alnus japonica
    "japanese_larch": ("larch", "gold"),             # Larix kaempferi
    "siberian_larch": ("larch", "gold"),             # Larix sibirica
    "azalea": ("deciduous", "red"),                  # Rhododendron japonicum / kaempferi: deciduous or half so
    "kudzu": ("deciduous", "yellow_brown"),          # Pueraria: dies back to bare vines
    # ---- Africa, the Middle East, South Asia (af_trees, as_trees) ----
    "baobab": ("dry", "dry"),                        # Adansonia digitata
    "grandidier_baobab": ("dry", "dry"),             # Adansonia grandidieri
    "teak": ("dry", "dry"),                          # Tectona grandis
    "mopane": ("dry", "dry"),                        # Colophospermum mopane: yellow and red before it drops
    "miombo": ("dry", "dry"),                        # Brachystegia: bare briefly, then a red flush
    "guinea_woodland": ("dry", "dry"),               # Isoberlinia, Daniellia
    "tropical_dry_tree": ("dry", "dry"),             # the dry forest's many deciduous trees
    "silver_terminalia": ("dry", "dry"),             # Terminalia sericea
    "gum_arabic": ("dry", "dry"),                    # Senegalia senegal
    "nere": ("dry", "dry"),                          # Parkia biglobosa
    "kigelia": ("semi", "dry"),                      # Kigelia africana: deciduous where the dry season is long
    "shea": ("semi", "dry"),                         # Vitellaria paradoxa
    "sal": ("semi", "dry"),                          # Shorea robusta: leafless only a few weeks
    "neem": ("semi", "dry"),                         # Azadirachta indica
    "khejri": ("semi", "dry"),                       # Prosopis cineraria
    "camel_thorn": ("semi", "dry"),                  # Vachellia erioloba
    "umbrella_thorn": ("semi", "dry"),               # Vachellia tortilis
    "whistling_thorn": ("semi", "dry"),              # Vachellia drepanolobium
    "sweet_thorn": ("semi", "dry"),                  # Vachellia karroo
    "fever_tree": ("semi", "dry"),                   # Vachellia xanthophloea
    "faidherbia": ("reverse", "dry"),                # Faidherbia albida: bare in the rains, green in the dry season
    "chinese_tallow": ("deciduous", "red_orange"),   # Triadica sebifera
    "himalayan_birch": ("deciduous", "yellow"),      # Betula utilis
    "persian_oak": ("deciduous", "russet"),          # Quercus brantii
    "pistachio_wild": ("deciduous", "red"),          # Pistacia atlantica / khinjuk
    "turanga_poplar": ("deciduous", "yellow"),       # Populus euphratica
    "tamarisk": ("deciduous", "yellow_brown"),       # Tamarix: deciduous in the cold winters of its range
    "rhigozum": ("dry", "dry"),                      # Rhigozum trichotomum
    "peepal": ("semi", "dry"),                       # Ficus religiosa: bare a short while in the dry season
    "monkeypod": ("semi", "dry"),                    # Samanea saman
    "rubber_tree": ("semi", "yellow_brown"),         # Hevea brasiliensis: yearly wintering
    "plumeria": ("dry", "dry"),                      # Plumeria rubra
    # ---- South America (sa_trees) ----
    "lenga": ("deciduous", "red"),                   # Nothofagus pumilio: red and orange
    "nire": ("deciduous", "red"),                    # Nothofagus antarctica
    "espinillo": ("deciduous", "yellow_brown"),      # Vachellia caven: bare in the Pampas winter
    "ipe_amarelo": ("dry", "dry"),                   # Handroanthus: bare, then all yellow flowers
    "ipe_roxo": ("dry", "dry"),                      # Handroanthus impetiginosus
    "caatinga_thorn": ("dry", "dry"),                # the caatinga ("white forest"): grey and bare in the dry season
    "umbuzeiro": ("dry", "dry"),                     # Spondias tuberosa
    "commiphora": ("dry", "dry"),                    # Commiphora
    "palo_santo": ("dry", "dry"),                    # Bulnesia sarmientoi
    "chanar": ("dry", "dry"),                        # Geoffroea decorticans
    "algarrobo": ("semi", "dry"),                    # Prosopis alba / chilensis
    "quebracho_colorado": ("semi", "dry"),           # Schinopsis
    "cerrado_tree": ("semi", "dry"),                 # the cerrado's trees: many shed in the dry season
    "jequitiba": ("semi", "dry"),                    # Cariniana
    "saman": ("semi", "dry"),                        # Samanea saman
    "fuchsia": ("semi", "yellow_brown"),             # Fuchsia magellanica
    "calafate": ("semi", "red"),                     # Berberis microphylla
    # ---- Oceania (oc_trees) and Australia (plants) ----
    "beach_almond": ("semi", "red"),                 # Terminalia catappa: turns red twice a year and drops
    "binuang": ("semi", "dry"),                      # Octomeles sumatrana
    "kwila": ("semi", "dry"),                        # Intsia bijuga
    "boab": ("dry", "dry"),                          # Adansonia gregorii
    "kurrajong": ("semi", "dry"),                    # Brachychiton populneus
    "bottle_tree": ("semi", "dry"),                  # Brachychiton rupestris
}

# Kinds whose habit is a judgement on mixed evidence (several species behind one picture, or one that behaves
# differently through its range): listed for whoever checks the list.
UNSURE = (
    "mexican_oak", "azalea", "blueberry_heath", "wormwood", "kudzu", "kigelia", "shea", "camel_thorn", "umbrella_thorn",
    "whistling_thorn", "sweet_thorn", "fever_tree", "tamarisk", "khejri", "peepal", "monkeypod", "rubber_tree", "algarrobo",
    "quebracho_colorado", "cerrado_tree", "jequitiba", "saman", "fuchsia", "calafate", "binuang", "kwila", "kurrajong",
    "bottle_tree", "espinillo", "mesquite", "california_oak", "eastern_oak",
    # kept evergreen though one look at them might say otherwise
    "scrub_oak",        # mostly Quercus turbinella (evergreen); one of its pictures is a Gambel oak, which is deciduous
    "alhagi", "calligonum", "saxaul", "retama", "broom",   # leafless or green-stemmed: they look the same all year
    "bracken",          # dies back russet in autumn, but is painted as a rosette: no twin to thin
)


# the painters of conifers: what falls from them is needles and cones (the game's floor under a mixed stand)
NEEDLE_PAINTERS = ("conifer", "juniper_conifer", "krummholz_mat", "jp_creeping_pine", "dead_conifer", "jp_stand", "sa_tree_whorled")


def habit_of(kind: str) -> tuple[str, str]:
    """(habit, autumn family) of a kind: evergreen if it is not named."""
    return HABITS.get(kind, ("evergreen", "yellow_brown"))
