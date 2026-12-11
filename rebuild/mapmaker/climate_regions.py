"""The seasons: the climate regions of the world and which one each ecoregion of each pack lies in.

Writes two kinds of file:
  ../game/data/climate.json               the climate regions, from the seasonal calendar table (section 2.2) of
                                          muse-bridge/reviewed/2026-12-10-seasonal-weather-integration-v2.md:
                                          for each region and each calendar month, how wet the ground is, how much
                                          of it lies under snow, how much of the water is frozen, and how high the
                                          rivers run (drought to flood)
  ../game/data/maps/<pack>/climate.json   for each ecoregion of the pack's map.json, the climate region it lies in

Real gridded climate data (WorldClim) could not be reached when this was written, so the numbers come from the
table and from plain rules, not from measurements:
  - wet: 1 in the table's wet season, 0 in its dry season, 0.5 in the months it names as neither; some rows set
    their own (a "relatively dry" season is not bone dry).
  - snow: the share of the ground under lying snow in the months the table gives a snowpack or a freeze; 1 in
    the heart of that window, less at its ends. A region whose snow the table puts "at altitude" (the Alps'
    passes, the Pyrenees, the Atlas) has a height under which its snow fades out (snow_above_m). Every region
    also takes snow above a snowline the game works out from the latitude and the date (Seasons.snowline).
  - frozen: the share of the rivers and lakes under ice (the table's freeze or ice window).
  - flood: -1 the worst drought to 1 the worst flood, as the game's "Drought to flood" setting has it. Highest
    in the table's flood peak months (lagged as the table says: the Okavango peaks four months after its rain,
    the Pantanal three, the Amazon two to three), lowest in the months furthest from them, and run between.
    "amp" says how far a region's rivers swing: the great flood-pulse wetlands most, deserts not at all.
Months are calendar months at the place (January is January in both hemispheres: the table gives the southern
regions' seasons in calendar months too, so nothing is flipped).

Every ecoregion gets a region. Most are named by the table, or plainly belong to a row's country; the rest
(the eastern United States, Mexico's highlands, the Pampas, Java...) are given the row nearest them by
climate, and each pack's climate.json lists those under "guessed", so they can be put right when better data
comes. A row that the table splits in two (East Asia's north and interior, the Malay coast that swaps seasons,
the Niger's inland delta, the Dry Valleys) has a second region of its own with "row" the same.

  python climate_regions.py              writes them all
  python climate_regions.py --list       prints every ecoregion and its region, guessed ones marked
"""
import argparse
import json
import os
import re
import sys

import numpy as np

import sheets

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "..", "game")
MAPS = os.path.join(GAME, "data", "maps")
MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]


def months(spec: str, base: float = 0.0) -> list:
    """Twelve values from a spec such as "Nov-Mar, Oct=0.5, Apr=0.6": a range or a month alone is 1 (or the
    value after =), every month not named is `base`. Later parts win."""
    out = [base] * 12
    for part in [p.strip() for p in spec.split(",") if p.strip()]:
        value = 1.0
        if "=" in part:
            part, value = part.split("=")
            value = float(value)
        ends = part.split("-")
        first = MONTHS.index(ends[0].strip())
        last = MONTHS.index(ends[-1].strip())
        m = first
        while True:
            out[m] = value
            if m == last:
                break
            m = (m + 1) % 12
    return out


def wetness(wet: str, dry: str = "", between: float = 0.5, wet_value: float = 1.0, dry_value: float = 0.0) -> list:
    """The ground's wetness by month: the wet season's months wet_value, the dry season's dry_value, the rest `between`."""
    out = [between] * 12
    if dry:
        for m, v in enumerate(months(dry)):
            if v > 0.0:
                out[m] = dry_value * v if dry_value else 0.0
    if wet:
        for m, v in enumerate(months(wet)):
            if v > 0.0:
                out[m] = wet_value * v
    return out


def flood(peak: str, low: str = "", amp: float = 0.5, low_amp: float = None) -> list:
    """The rivers by month: +amp in the peak months, -low_amp in the low months (the months furthest from the
    peak if none are given), run evenly between by how far a month is from the nearest of each."""
    if not peak:
        return [0.0] * 12
    high = [m for m, v in enumerate(months(peak)) if v > 0.0]
    far = lambda a, b: min((a - b) % 12, (b - a) % 12)
    if low:
        lows = [m for m, v in enumerate(months(low)) if v > 0.0]
    else:
        reach = [min(far(m, h) for h in high) for m in range(12)]
        lows = [m for m in range(12) if reach[m] == max(reach)]
    low_amp = amp * 0.7 if low_amp is None else low_amp
    out = []
    for m in range(12):
        to_high = min(far(m, h) for h in high)
        to_low = min(far(m, l) for l in lows)
        share = to_high / max(to_high + to_low, 1)
        out.append(round(amp + (-low_amp - amp) * share, 3))
    return out


def lagged(wet: list, by: int = 1, amp: float = 0.2) -> list:
    """Where the table gives no flood peak: the rivers follow the rain a month behind, a little."""
    return [round(amp * (2.0 * wet[(m - by) % 12] - 1.0), 3) for m in range(12)]


def region(row, key, name, wet, snow="", frozen="", flood_by=None, snow_above_m=None, snowline_up_m=0.0, note=""):
    r = {"id": key, "row": row, "name": name, "wet": [round(v, 2) for v in wet], "snow": months(snow) if snow else [0.0] * 12,
         "frozen": months(frozen) if frozen else [0.0] * 12, "flood": flood_by if flood_by is not None else lagged(wet)}
    if snow_above_m is not None:
        r["snow_above_m"] = snow_above_m
    if snowline_up_m:
        r["snowline_up_m"] = snowline_up_m
    if note:
        r["note"] = note
    return r


# The table, row by row. Each line's words are the table's; the numbers are read from them.
REGIONS = [
    region(1, "alaska_interior", "Alaska Range & interior Alaska (Denali, Brooks Range)", wetness("Jun-Aug", "", 0.4),
           "Nov-Mar, Oct=0.6, Apr=0.7", "Nov-Mar, Oct=0.6, Apr=0.8", flood("May-Jun", "Feb-Mar", 0.6, 0.4)),
    region(2, "canada_arctic", "Canadian High Arctic & Hudson Bay (Churchill, Great Slave)", wetness("Jul-Aug", "", 0.4),
           "Oct-May, Jun=0.5, Sep=0.4", "Nov-Jun, Oct=0.6, Jul=0.4", flood("Jun", "Feb-Apr", 0.5, 0.4)),
    region(3, "canadian_rockies", "Canadian Rockies (Banff-Jasper)", wetness("Jun", "", 0.5),
           "Nov-Apr, Oct=0.5, May=0.5", "Dec-Feb, Nov=0.5, Mar=0.5", flood("May-Jun", "Jan-Mar", 0.5, 0.4), snow_above_m=1000),
    region(4, "us_west_coast", "US West Coast & California (Redwood Coast, SF)", wetness("Nov-Apr", "May-Oct"),
           flood_by=flood("Dec-Feb", "Aug-Sep", 0.4, 0.4)),
    region(5, "pacific_nw", "Pacific NW rainforest (Hoh/Olympic)", wetness("Oct-Mar", "Jul-Aug", 0.7),
           flood_by=flood("Nov-Jan", "Aug-Sep", 0.5, 0.3)),
    region(6, "great_basin", "Great Basin & Bonneville (Great Salt Lake)", wetness("Nov-Mar", "Apr-Oct", 0.3, 0.6),
           "Dec-Feb=0.3", "Dec-Feb=0.3", lagged(wetness("Nov-Mar", "Apr-Oct", 0.3, 0.6), 1, 0.15)),
    region(7, "colorado_plateau", "Colorado Plateau & Canyon Country (Grand Canyon, Moab, Canyonlands)", wetness("Jul-Sep", "Apr-Jun", 0.4),
           "Dec-Feb, Nov=0.4, Mar=0.5", "", flood("Jul-Sep", "May-Jun", 0.3, 0.3), snow_above_m=1800),
    region(8, "sonoran", "Sonoran Desert & Baja", wetness("Jul-Sep, Dec-Feb=0.4", "Oct-Jun"),
           flood_by=flood("Aug-Sep", "Apr-Jun", 0.3, 0.3)),
    region(9, "mojave", "Mojave & Death Valley / Big Bend", wetness("Jul-Sep=0.5", "Oct-Jun"),
           flood_by=flood("Aug", "Apr-Jun", 0.2, 0.3)),
    region(10, "great_plains", "Great Plains / Tornado Alley", wetness("Mar-Jun", "Jul-Aug"),
           "Dec-Feb=0.5", "Dec-Feb=0.6", flood("Apr-Jun", "Aug-Sep", 0.4, 0.3)),
    region(11, "us_southeast", "US Southeast & Gulf (Everglades)", wetness("May=0.6, Jun-Oct", "Nov-Apr"),
           flood_by=flood("Sep-Oct", "Apr-May", 0.5, 0.4)),
    region(12, "se_swamps", "Okefenokee / SE swamps", wetness("Jun-Sep", "Oct-May", 0.5, 1.0, 0.3),
           flood_by=flood("Jan-Mar", "Oct-Nov", 0.3, 0.3)),
    region(13, "hawaii", "Hawai'i (Kilauea)", wetness("Oct-Apr", "May-Sep", 0.5, 1.0, 0.3)),
    region(14, "central_america", "Central America & Caribbean coasts", wetness("May-Nov", "Dec-Apr"),
           flood_by=flood("Sep-Oct", "Mar-Apr", 0.5, 0.4)),
    region(15, "amazon", "Amazon Basin (Mamiraua, varzea)", wetness("Dec-May", "Jun-Nov", 0.5, 1.0, 0.3),
           flood_by=flood("May-Jul, Jun", "Oct-Nov", 0.9, 0.8), note="flood: river peak May-Jul (June), low Oct-Nov: two to three months after the rain"),
    region(16, "amazon_delta", "Amazon Delta & mangrove coast (Belem-Macapa)", wetness("Dec-May", "Jun-Nov", 0.5, 1.0, 0.3),
           flood_by=flood("Apr-Jun", "Oct-Nov", 0.5, 0.4), note="the crossing schedule is a tide table, not a season (tides not modelled yet)"),
    region(17, "guianas", "Guianas & Orinoco / Gran Sabana", wetness("May-Jul, Dec-Jan", "Feb-Apr, Sep-Nov"),
           flood_by=flood("Jun-Jul", "Oct-Nov", 0.5, 0.4)),
    region(18, "pantanal", "Pantanal", wetness("Oct-Mar", "Apr-Sep"),
           flood_by=flood("Feb-May", "Sep-Oct", 0.9, 0.7), note="flood about three months behind the rain"),
    region(19, "cerrado", "Cerrado & Caatinga (Emas, Serra da Capivara)", wetness("Oct-Apr", "May-Sep"),
           flood_by=flood("Dec-Feb", "Aug-Sep", 0.4, 0.4)),
    region(20, "chaco", "Gran Chaco (Kaa-Iya)", wetness("Nov-Mar", "Apr-Oct"),
           flood_by=flood("Dec-Feb", "Aug-Sep", 0.4, 0.4)),
    region(21, "ne_brazil", "NE Brazil coast (Lencois Maranhenses)", wetness("Jan-Jun", "Jul-Dec"),
           flood_by=flood("May-Aug", "Nov-Dec", 0.6, 0.5), note="lagoons full May-Aug (ICMBio)"),
    region(22, "paramo", "Paramo & northern Andes (Chingaza)", wetness("Mar-May, Oct-Nov", "Dec-Feb, Jun-Aug", 0.7, 1.0, 0.5),
           flood_by=flood("Apr-May, Oct-Nov", "Jan-Feb, Jul-Aug", 0.3, 0.2), note="cold-wet sponge ground the year round"),
    region(23, "altiplano", "Altiplano & Salar de Uyuni", wetness("Nov-Mar", "May-Aug", 0.4),
           frozen="May-Aug=0.3", flood_by=flood("Jan-Mar", "Jul-Sep", 0.5, 0.4), snowline_up_m=1000,
           note="arid: snow lies only on the highest ground (snowline raised)"),
    region(24, "atacama", "Atacama & Atacama Coast (Valle de la Luna, Pan de Azucar)", [0.0] * 12, flood_by=[0.0] * 12, snowline_up_m=1500,
           note="driest region in the game: nothing changes with the months but the light"),
    region(25, "med_chile", "Mediterranean Chile & central valley", wetness("May-Aug", "Sep-Apr"),
           "Jun-Sep, May=0.4, Oct=0.4", "", flood("Jun-Jul", "Feb-Mar", 0.4, 0.4), snow_above_m=1500),
    region(26, "patagonia", "Patagonia (Torres del Paine, Fitz Roy, Valdes)", wetness("Apr-Aug", "", 0.4),
           "Jun-Aug=0.6, May=0.3, Sep=0.3", "Jun-Aug=0.5", flood("Nov-Dec", "Mar-Apr", 0.4, 0.3), note="eastern steppe dry the year round"),
    region(27, "tierra_del_fuego", "Tierra del Fuego", wetness("Mar-May", "", 0.7),
           "Jun-Aug, May=0.5, Sep=0.5", "Jun-Aug=0.5", lagged(wetness("Mar-May", "", 0.7), 1, 0.15)),
    region(28, "galapagos", "Galapagos Highlands", wetness("Jan-May", "Jun-Dec", 0.5, 1.0, 0.2)),
    region(29, "maghreb", "North Africa / Maghreb coast (Erg Chebbi edge)", wetness("Nov-Mar", "Apr-Oct"),
           "Dec-Feb, Nov=0.4, Mar=0.5", "", flood("Dec-Feb", "Jul-Sep", 0.3, 0.3), snow_above_m=1800, note="snow on the Atlas"),
    region(30, "sahara", "Sahara core (Tenere)", wetness("Jul-Sep=0.2", "Oct-Jun"), flood_by=[0.0] * 12),
    region(31, "sahel", "Sahel & West African savanna", wetness("Jun-Sep", "Oct-May"),
           flood_by=flood("Aug-Sep", "Apr-May", 0.6, 0.6)),
    region(31, "niger_inland_delta", "Sahel: the Niger's inland delta and the great swamps (row 31's note)", wetness("Jun-Sep", "Oct-May"),
           flood_by=flood("Sep-Nov", "May-Jun", 0.8, 0.6), note="the flood crests Sep-Nov after the Guinea highlands' rain: the same lag machine as the Okavango"),
    region(32, "congo", "Congo Basin (Nouabale-Ndoki)", wetness("Mar-May, Jun-Jul=0.7, Aug-Nov", "Dec-Feb", 0.7, 1.0, 0.4),
           flood_by=flood("Oct-Nov", "Feb-Mar", 0.5, 0.3), note="near-seasonless: the dry season is only less mud"),
    region(33, "east_africa", "East African highlands & savanna (Serengeti, Turkana)", wetness("Mar-May, Oct-Dec=0.8", "Jan-Feb, Jun-Sep"),
           flood_by=flood("Apr-May", "Aug-Sep", 0.4, 0.4)),
    region(34, "ethiopia", "Ethiopian Highlands (Simien, Danakil edge)", wetness("Jun-Sep", "Oct-May"),
           flood_by=flood("Jul-Aug", "Mar-Apr", 0.5, 0.4)),
    region(35, "okavango", "Okavango & Makgadikgadi (Botswana)", wetness("Nov-Mar", "Apr-Oct"),
           flood_by=flood("Jul-Aug", "Nov-Dec", 0.9, 0.6), note="the inverted flood: it peaks in the dry season, about four months after the Angolan highlands' rain"),
    region(36, "zambezi", "Zambezi & Luangwa (Victoria Falls, S. Luangwa)", wetness("Nov-Apr", "May-Oct"),
           flood_by=flood("Apr-May", "Oct-Nov", 0.6, 0.5)),
    region(37, "kalahari", "Southern African interior (Kalahari, Namibia interior)", wetness("Dec-Mar", "Apr-Nov"),
           flood_by=flood("Jan-Feb", "Sep-Oct", 0.3, 0.3)),
    region(38, "namib", "Namib & Skeleton Coast", wetness("Feb-Apr=0.3", "May-Jan"), flood_by=[0.0] * 12),
    region(39, "madagascar_west", "Madagascar west (Baobabs, Tsingy)", wetness("Nov-Apr", "May-Oct"),
           flood_by=flood("Jan-Feb", "Sep-Oct", 0.6, 0.5)),
    region(40, "cape", "Cape & SW South Africa", wetness("May-Aug", "Nov-Mar"),
           "Jun-Aug", "", flood("Jun-Jul", "Feb-Mar", 0.4, 0.4), snow_above_m=1500),
    region(41, "mediterranean", "W & S Europe Mediterranean (Camargue, Bardenas, Ordesa, Picos S slopes)", wetness("Oct-Apr", "Jun-Aug"),
           "Dec-Mar, Nov=0.5, Apr=0.6", "", flood("Oct-Nov", "Jul-Aug", 0.4, 0.4), snow_above_m=1600, note="snow in the Pyrenees"),
    region(42, "atlantic_europe", "Atlantic NW Europe (Burren/Connemara, Flow Country, Harris, Geiranger)", wetness("Oct-Jan", "", 0.6),
           "Dec-Mar, Nov=0.3, Apr=0.3", "", flood("Dec-Feb", "Jul-Aug", 0.4, 0.3), snow_above_m=700, note="snow at altitude only"),
    region(43, "central_europe", "Central/East Europe forest & plain (Bialowieza, Danube Delta)", wetness("Mar, May-Aug, Oct=0.9", "", 0.5),
           "Jan-Feb=0.8, Dec=0.5, Mar=0.4", "Jan-Feb, Dec=0.6, Mar=0.4", flood("Apr-May", "Sep-Oct", 0.5, 0.3),
           note="rasputitsa (the mud seasons) in March and October"),
    region(44, "alps", "Alps & Carpathians (Triglav, Transfagarasan, Hardangervidda)", wetness("Jun-Aug=0.7", "", 0.5),
           "Nov-Apr, Oct=0.5, May=0.6", "Dec-Feb=0.4", flood("May-Jun", "Jan-Feb", 0.5, 0.3), snow_above_m=1200,
           note="snow Oct-May on the passes; the valleys may stay clear"),
    region(45, "iceland_highlands", "Iceland Highlands (Fjallabak/Landmannalaugar)", wetness("Sep-May", "Jun-Aug", 0.5, 1.0, 0.4),
           "Oct-May, Sep=0.4, Jun=0.4", "Nov-Apr=0.7", flood("Jul-Aug", "Feb-Mar", 0.5, 0.3), snow_above_m=300,
           note="glacial rivers also run highest in the afternoon (not modelled yet)"),
    region(46, "scandinavia", "Scandinavia & Lapland (Sarek, Lofoten)", wetness("Sep-Nov", "", 0.5),
           "Nov-Apr, Oct=0.5, May=0.6", "Dec-Apr, Nov=0.5, May=0.3", flood("May-Jun", "Feb-Mar", 0.5, 0.3)),
    region(47, "high_arctic_islands", "Svalbard & High Arctic islands (Scoresby, Franz Josef, Wrangel, Ellesmere, Banks)", wetness("Aug-Sep=0.6", "", 0.3),
           "Oct-May, Sep=0.6, Jun=0.6, Jul=0.3, Aug=0.2", "Oct-Jun, Jul=0.4", flood("Jun-Jul", "Feb-Apr", 0.3, 0.3)),
    region(48, "greenland_ice", "Greenland Ice Cap (Summit)", [0.0] * 12, "Jan-Dec", "Jan-Dec", [0.0] * 12, note="perennial ice"),
    region(49, "arabia", "Arabia - Rub' al Khali", wetness("Dec-Feb=0.2", "Mar-Nov"), flood_by=[0.0] * 12),
    region(50, "central_asia", "Central Asia steppe & Tien Shan / Altai / Pamir", wetness("Mar-May, Sep-Oct", "Jun-Aug"),
           "Dec-Feb, Nov=0.6, Mar=0.6", "Dec-Feb, Nov=0.5, Mar=0.5", flood("May-Jun", "Jan-Feb", 0.4, 0.3)),
    region(51, "mongolia_gobi", "Mongolia & the Gobi (Khongoryn Els)", wetness("Jun-Aug", "Sep-May"),
           "Dec-Feb=0.4", "Nov-Mar", flood("Jul-Aug", "Jan-Mar", 0.3, 0.3)),
    region(52, "siberia_taiga", "Siberia - taiga & Lena country (Baikal, Lena Pillars, Putorana, Yakutia)", wetness("Jun-Aug, Oct=0.8, May=0.8", "", 0.4),
           "Nov-Mar, Oct=0.6, Apr=0.7, May=0.2", "Nov-Apr, Oct=0.6, May=0.4", flood("May-Jun", "Feb-Mar", 0.7, 0.4),
           note="Lena freeze 13 Oct to breakup 28 Apr (first ice drift at Yakutsk about 19 May); rasputitsa Mar-Apr and Oct"),
    region(53, "ne_siberia_kamchatka", "NE Siberia & Kamchatka (Kolyma, Valley of Geysers)", wetness("Aug-Oct", "", 0.4),
           "Nov-Apr, Oct=0.6, May=0.6", "Nov-Apr, Oct=0.7, May=0.6", flood("May-Jun", "Feb-Mar", 0.5, 0.3), note="Kolyma freeze 1 Oct to 23 May"),
    region(54, "siberian_arctic", "Yamal & Siberian Arctic coast", wetness("Jul-Sep", "", 0.4),
           "Oct-May, Jun=0.4, Sep=0.4", "Oct-May, Jun=0.6, Sep=0.4", flood("Jun", "Feb-Apr", 0.5, 0.3),
           note="the late-summer thaw is the softest ground in the game"),
    region(55, "deccan", "South Asia - Deccan & W Ghats (Silent Valley)", wetness("Jun-Sep", "Oct-May"),
           flood_by=flood("Jul-Aug", "Apr-May", 0.6, 0.5), note="monsoon onset about 1 June: dust-dry May to saturated June"),
    region(56, "se_india", "SE India & Sri Lanka east coast (Tamil Nadu)", wetness("Oct-Dec", "Jan-Sep", 0.5, 1.0, 0.2),
           flood_by=flood("Nov", "Jul-Aug", 0.5, 0.4)),
    region(57, "himalaya_tibet", "Himalaya & Changtang / Tibetan Plateau", wetness("Jun-Sep", "Oct-May"),
           "", "Dec-Feb, Nov=0.5, Mar=0.5", flood("Jul-Aug", "Jan-Mar", 0.5, 0.4), snowline_up_m=1200,
           note="the plateau is arid: its snow lies on the highest ground, not all over it (snowline raised); passes by the snowline"),
    region(58, "east_asia", "East Asia (Zhangjiajie, Yangtze, Korea, Japan)", wetness("May-Sep", "Oct-Apr", 0.5, 1.0, 0.3),
           flood_by=flood("Jul", "Jan-Feb", 0.5, 0.4)),
    region(58, "east_asia_north", "East Asia, the north and interior (row 58's snow Dec-Feb)", wetness("Jun-Sep", "Oct-Apr", 0.5, 1.0, 0.2),
           "Dec-Feb=0.7, Nov=0.2, Mar=0.4", "Dec-Feb=0.7, Mar=0.3", flood("Jul-Aug", "Jan-Feb", 0.5, 0.4)),
    region(59, "se_asia", "SE Asia mainland & Malay Peninsula", wetness("May-Oct", "Nov-Apr"),
           flood_by=flood("Sep-Oct", "Mar-Apr", 0.6, 0.5)),
    region(59, "se_asia_east_coast", "SE Asia: the east coasts (Kelantan, Terengganu, Thai Gulf side, Annam), wet in the NE monsoon", wetness("Oct-Jan", "Feb-Apr", 0.6),
           flood_by=flood("Nov-Dec", "Apr-May", 0.6, 0.4), note="the coasts swap seasons"),
    region(60, "borneo", "Borneo & equatorial maritime continent (Danum)", wetness("Nov-Mar", "Jun-Sep", 0.75, 1.0, 0.5),
           flood_by=flood("Dec-Feb", "Aug-Sep", 0.4, 0.2), note="near-seasonless"),
    region(61, "sundarbans", "Sundarbans & Bengal Delta", wetness("Jun-Sep", "Nov-Apr"),
           flood_by=flood("Aug-Sep", "Mar-Apr", 0.7, 0.5), note="tides not modelled yet"),
    region(62, "top_end", "Australia - Top End & Kimberley (Kakadu, Gibb River Road)", [1.0, 1.0, 1.0, 0.7, 0.0, 0.0, 0.0, 0.0, 0.0, 0.1, 0.6, 0.85],
           flood_by=flood("Jan-Mar", "Sep-Oct", 0.8, 0.6), note="wet Nov-Apr, the monsoon Jan-Apr; the build-up Oct-Dec"),
    region(63, "red_centre", "Australia - Red Centre & Simpson (Uluru)", wetness("Dec-Feb=0.4", "Mar-Nov"),
           flood_by=flood("Jan-Feb", "Aug-Oct", 0.2, 0.2)),
    region(64, "gvd_nullarbor", "Australia - Great Victoria Desert & Nullarbor", [0.2] * 12, flood_by=[0.0] * 12),
    region(65, "se_australia", "Australia - SE & Tasmania (Tarkine)", wetness("Jun-Aug, May=0.75, Sep=0.75", "Dec-Feb", 0.5, 1.0, 0.3),
           "Jul-Aug, Jun=0.6, Sep=0.6, Oct=0.2", "", flood("Jul-Sep", "Feb-Mar", 0.4, 0.4), snow_above_m=1400, note="snow on the highlands"),
    region(66, "new_zealand", "New Zealand (Fiordland, Westland, Tongariro)", [0.8] * 12,
           "Jun-Aug, May=0.5, Sep=0.5", "", flood("Sep-Nov", "Feb-Mar", 0.3, 0.2), snow_above_m=1000, note="alpine snow"),
    region(67, "png", "PNG Highlands & Sepik", wetness("Dec-Mar", "Jun-Sep", 0.75, 1.0, 0.5),
           flood_by=flood("Jan-Feb", "Aug-Sep", 0.5, 0.3)),
    region(68, "new_caledonia", "New Caledonia (Grand Sud)", wetness("Nov-Apr", "May-Oct"),
           flood_by=flood("Jan-Mar", "Sep-Oct", 0.5, 0.4)),
    region(69, "pacific_islands", "Pacific islands (Tanna/Vanuatu)", wetness("Nov-Apr", "May-Oct", 0.5, 1.0, 0.2)),
    region(70, "antarctic_peninsula", "Antarctic Peninsula (Graham Land)", wetness("Dec-Feb=0.5", "Mar-Nov"),
           "Mar-Dec, Jan-Feb=0.8", "Apr-Nov, Dec-Mar=0.6", [0.0] * 12),
    region(71, "antarctic_interior", "Antarctic interior & coast (Dry Valleys, Ross edge, Plateau, Beardmore)", [0.0] * 12,
           "Jan-Dec", "Jan-Dec", [0.0] * 12, note="perennial ice"),
    region(71, "dry_valleys", "Antarctic: the ice-free ground of Victoria Land (the Dry Valleys)", [0.0] * 12,
           "Apr-Sep=0.3, Mar=0.2, Oct=0.2", "Jan-Dec", [0.0] * 12, note="the one ice-free driving surface, best in summer"),
]
BY_ID = {r["id"]: r for r in REGIONS}
ABOUT = ("The climate regions of the seasonal calendar table (row: its row number), each with twelve values, January first, in "
         "calendar months at the place (both hemispheres): wet, how wet the ground is (0 dry season, 1 wet season); snow, the share "
         "of the ground under lying snow; frozen, the share of rivers and lakes under ice; flood, how high the rivers run, -1 the "
         "worst drought to 1 the worst flood, as the map screen's Drought to flood setting has it. snow_above_m: the region's snow "
         "lies only above about this height (it fades out over 500 m below it). snowline_up_m: an arid region's snowline stands "
         "this much higher than the usual one for its latitude and the date (Seasons.snowline). Each pack's climate.json says "
         "which region each of its ecoregions lies in. Built by rebuild/mapmaker/climate_regions.py from the reviewed seasonal "
         "weather research of 2026-12-10, with no gridded climate data; do not edit by hand: change the table there.")


# Which region an ecoregion lies in. Rules are tried in order; the first that holds wins. Each is
# (region, how sure, test): "named" the table names the place, "fits" it plainly belongs to the row's country,
# "guess" no row fits and this is the nearest by climate. test(name, lon, lat, metres, pack) -> bool.
def has(*words):
    pattern = re.compile("|".join(words), re.IGNORECASE)
    return lambda n, lon, lat, h, p: bool(pattern.search(n))


def both(*tests):
    return lambda n, lon, lat, h, p: all(t(n, lon, lat, h, p) for t in tests)


def pack_is(*packs):
    return lambda n, lon, lat, h, p: p in packs


def box(west, south, east, north):
    return lambda n, lon, lat, h, p: lon is not None and west <= lon <= east and south <= lat <= north


RULES = [
    # the poles and the ice
    ("dry_valleys", "named", has("^South Victoria Land tundra")),
    ("antarctic_interior", "named", pack_is("ross_sea")),
    ("antarctic_peninsula", "named", pack_is("antarctic_peninsula")),
    ("iceland_highlands", "named", both(has("^Rock and Ice"), pack_is("europe"))),
    ("himalaya_tibet", "fits", both(has("^Rock and Ice"), pack_is("middle_east", "south_asia", "east_asia"))),
    ("greenland_ice", "guess", has("^Rock and Ice")),
    ("high_arctic_islands", "named", has("Arctic desert", "Kalaallit Nunaat", "Canadian High Arctic tundra")),
    ("iceland_highlands", "named", has("^Iceland")),
    ("scandinavia", "named", has("Scandinavian Montane Birch", "Scandinavian coastal conifer", "Kola Peninsula")),
    ("scandinavia", "fits", both(has("Scandinavian and Russian taiga"), pack_is("europe"))),
    ("siberian_arctic", "named", has("Yamal-Gydan", "Northwest Russian-Novaya Zemlya", "Taimyr", "Northeast Siberian coastal tundra")),
    ("ne_siberia_kamchatka", "named", has("Kamchatka", "Cherskii-Kolyma", "Northeast Siberian taiga", "Chukchi", "Russian Bering")),
    ("ne_siberia_kamchatka", "guess", has("Aleutian", "Alaska Peninsula", "Sakhalin")),
    ("siberia_taiga", "named", has("East Siberian taiga", "Trans-Baikal", "West Siberian taiga", "Western Siberian hemiboreal",
                                   "South Siberian forest steppe", "Urals montane")),
    ("siberia_taiga", "fits", has("Scandinavian and Russian taiga", "Da Hinggan", "Okhotsk-Manchurian")),
    ("siberia_taiga", "guess", has("Sayan montane", "Sayan alpine", "Central Canadian Shield", "Midwest Canadian Shield", "Mid-Canada Boreal",
                                   "Eastern Canadian forests", "Eastern Canadian Shield taiga")),
    # North America
    ("alaska_interior", "named", has("Brooks-British", "Interior Alaska", "Interior Yukon", "Alaska-St. Elias", "Copper Plateau", "Arctic foothills")),
    ("alaska_interior", "fits", has("Ahklun", "Beringia", "Ogilvie", "Watson Highlands", "Cook Inlet")),
    ("alaska_interior", "guess", has("Arctic coastal tundra")),
    ("canada_arctic", "named", has("Northern Canadian Shield taiga", "Northwest Territories taiga", "Southern Hudson Bay", "Canadian Low Arctic",
                                   "Canadian Middle Arctic")),
    ("canada_arctic", "fits", has("Muskwa-Slave Lake", "Davis Highlands", "Torngat")),
    ("canadian_rockies", "named", has("Northern Rockies", "Alberta-British Columbia foothills")),
    ("canadian_rockies", "fits", has("Central British Columbia Mountain", "Northern Cordillera", "Fraser Plateau", "North Cascades", "Okanogan")),
    ("canadian_rockies", "guess", has("South Central Rockies", "Colorado Rockies", "Wasatch", "Blue Mountains forests", "Central-Southern Cascades",
                                      "Eastern Cascades", "Montana Valley")),
    ("pacific_nw", "named", has("Central Pacific Northwest coastal", "Puget lowland")),
    ("pacific_nw", "fits", has("Northern Pacific Alaskan coastal", "Pacific Coastal Mountain icefields", "Queen Charlotte", "British Columbia coastal",
                               "Willamette")),
    ("us_west_coast", "named", has("Northern California coastal", "California ")),
    ("us_west_coast", "fits", has("Santa Lucia", "Sierra Nevada forests", "Klamath-Siskiyou")),
    ("great_basin", "named", has("Great Basin")),
    ("great_basin", "guess", has("Snake-Columbia", "Wyoming Basin", "Palouse")),
    ("colorado_plateau", "named", has("Colorado Plateau", "Arizona Mountains")),
    ("sonoran", "named", has("Sonoran", "Baja California", "Gulf of California", "San Lucan", "Sierra de la Laguna")),
    ("mojave", "named", has("Mojave", "Chihuahuan")),
    ("great_plains", "named", has("mixed grasslands", "shortgrass prairie", "tallgrass prairie", "Cross-Timbers")),
    ("great_plains", "guess", has("Edwards Plateau", "Canadian Aspen", "Central US forest-grasslands", "Texas blackland")),
    ("us_southeast", "named", has("Everglades", "Southeast US mixed woodlands", "Western Gulf coastal")),
    ("us_southeast", "guess", has("Mississippi lowland", "Piney Woods", "East Central Texas", "Bermuda", "Bahamian pineyards")),
    ("se_swamps", "named", has("Southeast US conifer savannas")),
    ("se_swamps", "guess", has("Mid-Atlantic US coastal")),
    ("east_asia", "guess", has("Appalachian Piedmont", "Ozark Mountain", "Interior Plateau US", "Appalachian mixed mesophytic", "Appalachian-Blue Ridge")),
    ("central_europe", "guess", has("Allegheny", "Northeast US Coastal", "Atlantic coastal pine barrens", "Great Lakes forests", "Great Lakes lowland", "Ozark Highlands",
                                    "Upper Midwest", "New England-Acadian", "Gulf of St. Lawrence", "Eastern Canadian Forest-Boreal")),
    ("hawaii", "named", has("Hawai'i")),
    ("sonoran", "guess", has("Tamaulipan")),
    ("central_america", "named", has("Central American", "Isthmian", "Costa Rican", "Panamanian", "Talamancan", "Miskito", "Belizian",
                                     "Mesoamerican", "Cuban", "Hispaniolan", "Jamaican", "Puerto Rican", "Leeward Islands", "Windward Islands",
                                     "Lesser Antillean", "Bahamian-Antillean", "Cayos Miskitos", "Trinidad and Tobago", "Enriquillo",
                                     "Caribbean shrublands", "Yucat", "Petén", "Veracruz", "Chiapas", "Pantanos de Centla", "Tuxtlas",
                                     "Motagua", "Chimalapas")),
    ("central_america", "fits", both(has("Pacific mangroves", "Chocó-Darién"), pack_is("north_america"))),
    ("central_america", "guess", has("Bajío", "Balsas", "Jalisco", "Sinaloan", "Oaxaca", "Sierra Madre", "Trans-Mexican", "Central Mexican",
                                     "Meseta Central", "Tehuacán", "Islas Revillagigedo", "Southern Pacific dry forests",
                                     "Araya and Paria", "Paraguaná", "La Costa xeric", "Lara-Falcón", "Guajira", "Maracaibo", "Catatumbo",
                                     "Magdalena-Urabá", "Sinú Valley", "Cordillera La Costa", "Apure-Villavicencio")),
    # South America
    ("amazon_delta", "named", has("Marajó", "Gurupa", "Amazon-Orinoco-Southern Caribbean mangroves", "Tocantins/Pindare")),
    ("guianas", "named", has("Guianan", "Pantepui", "Llanos", "Orinoco")),
    ("amazon", "named", has("várzea", "Japurá", "Solimões", "Juruá", "Purus", "Madeira", "Tapajós", "Xingu", "Uatumã", "Napo", "Ucayali",
                            "Southwest Amazon", "Caqueta", "Negro-Branco", "Rio Negro campinarana", "Iquitos")),
    ("pantanal", "named", has("^Pantanal")),
    ("pantanal", "guess", has("Beni savanna")),
    ("ne_brazil", "named", has("Northeast Brazil restingas", "Maranhão")),
    ("ne_brazil", "fits", has("Pernambuco", "Caatinga Enclaves")),
    ("cerrado", "named", has("^Cerrado", "^Caatinga$", "Campos Rupestres", "Brazilian Atlantic dry", "Bahia interior", "Mato Grosso", "Chiquitano")),
    ("cerrado", "guess", has("Bahia coastal", "Serra do Mar", "Alto Paraná", "Araucaria", "Atlantic Coast restingas", "Southern Atlantic Brazilian mangroves")),
    ("chaco", "named", has("Chaco")),
    ("chaco", "guess", has("Mesopotamian savanna", "Paraná flooded", "Espinal", "Humid Pampas", "Uruguayan")),
    ("paramo", "named", has("páramo")),
    ("paramo", "fits", has("Northwest Andean montane", "Cordillera Oriental montane", "Magdalena Valley montane", "Cauca Valley montane",
                           "Venezuelan Andes", "Eastern Cordillera Real", "Santa Marta montane")),
    ("paramo", "guess", has("Cauca Valley dry", "Magdalena Valley dry", "Patía", "Marañón")),
    ("borneo", "guess", has("Chocó-Darién", "Western Ecuador moist", "South American Pacific mangroves")),
    ("galapagos", "guess", has("Ecuadorian dry", "Tumbes-Piura", "Guayaquil")),
    ("atacama", "named", has("Atacama", "Sechura")),
    ("atacama", "guess", has("San Félix")),
    ("altiplano", "named", has("puna")),
    ("altiplano", "guess", has("Yungas", "Bolivian montane dry", "High Monte")),
    ("med_chile", "named", has("Chilean Matorral")),
    ("med_chile", "guess", has("Southern Andean steppe", "Juan Fernández")),
    ("patagonia", "named", has("Patagonian steppe")),
    ("patagonia", "guess", has("Low Monte", "Valdivian")),
    ("tierra_del_fuego", "named", has("Magellanic")),
    ("tierra_del_fuego", "guess", has("Scotia Sea Islands")),
    # Africa and the Middle East
    ("maghreb", "named", both(has("^Mediterranean", "North Saharan Xeric", "Saharan halophytics"), pack_is("africa"))),
    ("maghreb", "fits", both(has("^Mediterranean", "North Saharan Xeric", "Saharan halophytics"), box(-18.0, 20.0, 12.0, 37.0))),
    ("maghreb", "guess", has("Canary Islands")),
    ("sahara", "named", has("Sahara Desert", "Sahara desert", "Saharan Atlantic", "Tibesti", "Saharan montane", "Sahara Desert")),
    ("sahara", "fits", both(has("Red Sea coastal desert", "Nile Delta", "Saharan halophytics", "North Saharan Xeric", "^Mediterranean dry woodlands"),
                            pack_is("africa", "middle_east"))),
    ("niger_inland_delta", "named", has("Inner Niger Delta")),
    ("niger_inland_delta", "guess", has("Lake Chad flooded", "Sudd")),
    ("sahel", "named", has("Sahelian", "Sudanian savanna")),
    ("sahel", "fits", has("Mandara", "Jos Plateau", "Guinean forest-savanna")),
    ("sahel", "guess", has("Guinean montane")),
    ("ethiopia", "named", has("Ethiopian")),
    ("ethiopia", "guess", has("Southwest Arabian")),
    ("east_africa", "named", has("Serengeti", "East African montane", "Albertine Rift", "Rwenzori", "Masai xeric", "Acacia-Commiphora", "East African halophytics",
                                 "Victoria Basin")),
    ("east_africa", "fits", has("Horn of Africa", "Hobyo", "Eastern Arc", "Northern Swahili", "East African mangroves")),
    ("congo", "named", has("Congolian lowland", "Congolian swamp", "Congolian coastal", "Central African mangroves", "Cross-Sanaga", "Mount Cameroon",
                           "Cameroon Highlands", "São Tomé")),
    ("congo", "fits", has("Northern Congolian Forest-Savanna")),
    ("congo", "guess", has("Guinean forests", "Guinean lowland", "Nigerian lowland", "Niger Delta swamp", "Cross-Niger", "Guinean mangroves")),
    ("okavango", "named", has("Makgadikgadi", "Zambezian flooded grasslands")),
    ("zambezi", "named", has("miombo", "Zambezian", "Itigi-Sumbu", "Southern Rift Montane", "Mulanje", "Nyanga-Chimanimani", "Angolan montane",
                             "Southern Swahili")),
    ("zambezi", "guess", has("Southern Congolian forest-savanna", "Western Congolian forest-savanna", "Angolan scarp", "Limpopo lowveld",
                             "Kwazulu Natal", "Maputaland", "Southern Africa mangroves")),
    ("kalahari", "named", has("Kalahari", "Etosha", "Namibian savanna", "Gariep", "Nama Karoo", "Angolan mopane")),
    ("kalahari", "guess", has("Highveld", "Central bushveld", "Drakensberg")),
    ("namib", "named", has("Namib Desert", "Kaokoveld")),
    ("namib", "guess", has("Ascension", "St. Helena")),
    ("cape", "named", has("Fynbos", "Renosterveld", "Succulent Karoo", "Namaqualand")),
    ("cape", "guess", has("Albany", "Knysna")),
    ("madagascar_west", "named", has("Madagascar")),
    ("madagascar_west", "guess", has("Comoros", "Aldabra", "Seychelles", "Ile Europa")),
    ("arabia", "named", has("Arabian", "Red Sea", "Al-Hajar", "Socotra", "South Iran Nubo-Sindian", "Djibouti", "Eritrean", "Somali montane xeric")),
    ("arabia", "guess", has("Registan", "Central Persian", "Kuh Rud")),
    ("maghreb", "guess", has("Mesopotamian shrub", "Syrian xeric", "Tigris-Euphrates", "Zagros")),
    # Europe, Anatolia, Central Asia
    ("mediterranean", "named", has("Pyrenees", "Northeast Spain and Southern France", "Cantabrian")),
    ("mediterranean", "fits", has("Iberian", "Illyrian", "Mediterranean", "sclerophyllous", "Corsican", "Crete", "Cyprus", "Appenine", "Apennine", "Pindus",
                                  "Crimean Submediterranean", "Southern Anatolian")),
    ("mediterranean", "guess", has("Po Basin", "Caspian Hyrcanian")),
    ("atlantic_europe", "named", has("Celtic", "Caledon", "North Atlantic moist", "Faroe")),
    ("atlantic_europe", "fits", has("European Atlantic", "English Lowlands")),
    ("atlantic_europe", "guess", has("Euxine-Colchic")),
    ("alps", "named", has("Alps", "Carpathian")),
    ("alps", "guess", has("Dinaric", "Rodope", "Caucasus")),
    ("central_europe", "named", has("Central European mixed", "Sarmatic", "Pannonian")),
    ("central_europe", "fits", has("Baltic mixed", "East European forest steppe", "Balkan mixed", "Western European broadleaf")),
    ("central_europe", "guess", has("Northern Anatolian")),
    ("central_asia", "named", has("Kazakh", "Tian Shan", "Altai", "Pamir", "Alai", "Junggar", "Emin Valley", "Central Asian")),
    ("central_asia", "fits", has("Pontic steppe", "Caspian lowland", "Kopet Dag", "Badghyz", "Azerbaijan")),
    ("central_asia", "guess", has("Anatolian steppe", "Eastern Anatolian", "Anatolian conifer", "Elburz", "Afghan", "Ghorat", "Hindu Kush",
                                  "Paropamisus", "Sulaiman", "Baluchistan")),
    # South Asia
    ("himalaya_tibet", "named", has("Tibet", "Himalayan", "Karakoram", "Kunlun", "Yarlung", "Changtang")),
    ("himalaya_tibet", "guess", has("Qaidam", "Hengduan", "Nujiang", "Qilian")),
    ("sundarbans", "named", has("Sundarbans")),
    ("sundarbans", "guess", has("Meghalaya", "Brahmaputra", "Terai-Duar", "Lower Gangetic")),
    ("se_india", "named", has("East Deccan dry-evergreen", "Sri Lanka dry-zone")),
    ("deccan", "named", has("Deccan", "Western Ghats", "Malabar", "Narmada", "Khathiar", "Chhota-Nagpur", "Orissa")),
    ("deccan", "fits", has("Upper Gangetic", "Godavari-Krishna")),
    ("deccan", "guess", has("Thar", "Aravalli", "Indus", "Rann of Kutch", "Sri Lanka", "Maldives")),
    # East and Southeast Asia
    ("mongolia_gobi", "named", has("Gobi", "Khangai", "Great Lakes Basin", "Selenge-Orkhon", "Mongolian-Manchurian")),
    ("mongolia_gobi", "guess", has("Daurian", "Alashan", "Ordos", "Helanshan", "Taklimakan", "Tarim", "Sayan Intermontane")),
    ("east_asia_north", "named", has("Hokkaido", "Central Korean", "Changbai", "Manchurian mixed", "Northeast China Plain", "Huang He",
                                     "Loess Plateau", "Bohai", "Nenjiang", "Amur meadow", "Suiphun", "Ussuri")),
    ("east_asia_north", "fits", has("Honshu alpine", "Nihonkai")),
    ("east_asia", "named", has("Southern Korea", "Taiheiyo", "Nansei", "Changjiang", "Jian Nan", "Daba", "Sichuan", "Guizhou", "Qin Ling",
                               "Qionglai", "Taiwan", "Ogasawara", "Yellow Sea")),
    ("east_asia", "fits", has("South China-Vietnam", "Hainan")),
    ("se_asia_east_coast", "named", has("Peninsular Malaysian")),
    ("se_asia_east_coast", "guess", has("Northern Vietnam lowland", "Northern Annamites", "Southern Vietnam lowland")),
    ("se_asia", "named", has("Indochina", "Irrawaddy", "Myanmar", "Chin Hills", "Mizoram", "Kayah-Karen", "Northern Triangle", "Northeast India-Myanmar",
                             "Tenasserim", "Khorat", "Thailand", "Chao Phraya", "Luang Prabang", "Cardamom", "Tonle Sap", "Annamites", "Red River")),
    ("se_asia", "guess", has("Andaman", "Nicobar", "Luzon", "South China Sea", "Yunnan")),
    ("borneo", "named", has("Borneo", "Kinabalu", "Sundaland", "Sunda Shelf", "Sumatran", "Mentawai", "Sulawesi")),
    ("borneo", "guess", has("Mindanao", "Sulu", "Palawan", "Negros-Panay", "Mindoro", "Palau", "Yap tropical", "Halmahera")),
    ("png", "named", has("New Guinea", "Papuan", "Huon", "Vogelkop", "Sepik", "Trans Fly", "Biak", "Yapen")),
    ("png", "guess", has("Java", "Christmas and Cocos", "Seram", "Buru", "Banda Sea", "Admiralty", "New Britain", "Louisiade", "Trobriand")),
    ("top_end", "guess", has("Lesser Sundas", "Sumba", "Timor")),
    ("new_caledonia", "named", has("New Caledonia")),
    ("pacific_islands", "named", has("Vanuatu", "Fiji", "Solomon")),
    # Australia and New Zealand
    ("top_end", "named", has("Arnhem", "Kimberly", "Victoria Plains", "Carpentaria", "Cape York")),
    ("top_end", "guess", has("Einasleigh", "Queensland tropical rain", "Brigalow")),
    ("red_centre", "named", has("Central Ranges", "Simpson", "Tirari-Sturt", "Great Sandy-Tanami")),
    ("red_centre", "guess", has("Gibson", "Pilbara", "Mitchell Grass", "Eastern Australia mulga")),
    ("gvd_nullarbor", "named", has("Great Victoria", "Nullarbor")),
    ("gvd_nullarbor", "guess", has("Western Australian Mulga", "Carnarvon", "Coolgardie", "Hampton")),
    ("cape", "guess", has("Jarrah-Karri", "Southwest Australia", "Esperance")),
    ("se_australia", "named", has("Tasmanian", "Australian Alps", "Southeast Australia")),
    ("se_australia", "fits", has("Murray-Darling", "Naracoorte", "Eyre and York", "Flinders-Lofty", "Eastern Australian temperate")),
    ("new_zealand", "named", pack_is("new_zealand")),
]


def pick(pack: str, name: str, at: dict) -> tuple:
    lon = at["lon"] if at else None
    lat = at["lat"] if at else None
    h = at["h50"] if at else None
    for key, sure, test in RULES:
        if test(name, lon, lat, h, pack):
            return key, sure
    return None, None


def check_table() -> None:
    for r in REGIONS:
        for part in ("wet", "snow", "frozen", "flood"):
            assert len(r[part]) == 12, (r["id"], part)
    rows = {r["row"] for r in REGIONS}
    assert rows == set(range(1, 72)), sorted(set(range(1, 72)) - rows)
    used = {key for key, _, _ in RULES}
    assert used <= set(BY_ID), used - set(BY_ID)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--list", action="store_true", help="print every ecoregion and its region")
    args = parser.parse_args()
    check_table()
    text = json.dumps({"format": 1, "about": ABOUT,
                       "months": MONTHS, "regions": REGIONS}, indent="\t", ensure_ascii=False)
    # each month list on one line, so a region reads as a table
    text = re.sub(r"\[\s*([^\[\]{}]*?)\s*\]", lambda m: "[" + ", ".join(v.strip() for v in m.group(1).split(",")) + "]", text)
    with open(os.path.join(GAME, "data", "climate.json"), "w") as f:
        f.write(text + "\n")
    missing = []
    guessed_all = []
    for pack in json.load(open(os.path.join(MAPS, "packs.json")))["packs"]:
        info = json.load(open(os.path.join(MAPS, pack, "map.json")))
        names = info["country"]["ecoregions"]
        places = centres(pack, info)
        mapping = {}
        guessed = []
        for k, name in enumerate(names):
            if k == 0:
                continue
            key, sure = pick(pack, name, places.get(k))
            if key is None:
                missing.append((pack, name, places.get(k)))
                continue
            mapping[name] = key
            if sure == "guess":
                guessed.append(name)
                guessed_all.append((pack, name, key))
            if args.list:
                print(f"{pack:20} {name:60} {key:22} {sure}")
        with open(os.path.join(MAPS, pack, "climate.json"), "w") as f:
            json.dump({"format": 1, "about": "The climate region (data/climate.json) each of this pack's ecoregions lies in. Built by "
                       "rebuild/mapmaker/climate_regions.py; do not edit by hand. guessed: ecoregions no row of the seasonal table fits, "
                       "given the row nearest them by climate.", "regions": mapping, "guessed": guessed}, f, indent="\t", ensure_ascii=False)
    for m in missing:
        print("NO REGION:", m)
    print(f"{len(REGIONS)} regions; {len(guessed_all)} ecoregions guessed")
    if missing:
        sys.exit(1)


def centres(pack: str, info: dict) -> dict:
    """The middle of each ecoregion on the land map, and its middle height: { index: {lon, lat, h50} }."""
    country = info["country"]
    regions = sheets.read(os.path.join(MAPS, pack, country["folder"]), country["sheet"])[:, :, 0]
    wide, high = info["land"]["width"], info["land"]["height"]
    rows, columns = np.nonzero(regions)
    values = regions[rows, columns]
    lon = info["west"] + (columns + 0.5) * (info["east"] - info["west"]) / wide
    lat = info["north"] - (rows + 0.5) * (info["north"] - info["south"]) / high
    out = {}
    for k in np.unique(values):
        these = values == k
        out[int(k)] = {"lon": float(lon[these].mean()), "lat": float(lat[these].mean()), "h50": None}
    return out


if __name__ == "__main__":
    main()
