# RustRig: credits, sources and third-party licences

This file is for the Steam release. Part 1 is what the players see (copy it to a Credits screen and ship it beside
the exe as CREDITS.txt). Part 2 records where every outside thing in the game came from and under what licence,
so it can be shown if anyone ever asks. Part 3 is the licence text the engine and libraries require.

Checked 2026-12-08 against rebuild/ at commit 8241075; fonts and UI kit added 2026-12-09. Add a line to Part 2 every time a picture, sound, font or
data set from outside comes into the game, with the page it came from and the date.

## Part 1: credits shown to players

RustRig by JimDoodling.

Map data
- Heights: Terrain Tiles (Mapzen/Tilezen on AWS). 3DEP, SRTM and GMTED2010 data courtesy of the U.S. Geological
  Survey. Australia terrain data (c) Commonwealth of Australia (Geoscience Australia) 2017, CC BY 4.0. Canada
  terrain data contains information licensed under the Open Government Licence - Canada. Mexico terrain data
  source: INEGI, Continental relief, 2016. ArcticDEM terrain data DEM(s) were created from DigitalGlobe, Inc.,
  imagery and funded under National Science Foundation awards 1043681, 1559691, and 1542736. Global ETOPO1 terrain
  data U.S. National Oceanic and Atmospheric Administration.
- Land cover and map colour: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021)
  processed by ESA WorldCover consortium. CC BY 4.0.
- Sand (Australia): ASTER Geoscience Map of Australia, silica index, (c) CSIRO and Geoscience Australia. CC BY 4.0.
- Ecoregions: Ecoregions 2017 (Dinerstein et al. 2017), (c) Resolve. CC BY 4.0.
- Place names: Natural Earth (public domain); GeoNames (geonames.org), CC BY 4.0, by way of the cities.json list.
- All map data has been changed for the game: cut to each continent, resized, recoloured and combined.
- CC BY 4.0: https://creativecommons.org/licenses/by/4.0/

Pictures
- The driver is "Universal Base Characters" by Quaternius (quaternius.com), CC0 (public domain), dressed, posed and
  painted for the game. Its moves come from Quaternius's "Universal Animation Library" 1 and 2, CC0 (public domain).

Sound
- Engine and door recordings from Pixabay (pixabay.com), used under the Pixabay Content License.

Fonts
- Barlow and Barlow Condensed, copyright 2017 The Barlow Project Authors (github.com/jpt/barlow).
- Saira Stencil One, copyright 2019 The Saira Stencil Project Authors (github.com/Omnibus-Type/Saira).
- Both under the SIL Open Font License 1.1 (text under Third-party licences, below).

Software
- Made with the Godot Engine (godotengine.org), MIT licence.
- Box2D by Erin Catto, MIT licence. godot-cpp, MIT licence.
- Portions of this software are copyright (c) The FreeType Project (www.freetype.org). All rights reserved.
- The full licence texts are below, under Third-party licences.

## Part 2: where everything came from

### Map data (rebuild/mapmaker; shipped as rebuild/game/data/maps/*)

| Data | Source | Licence | Sale allowed | Credit needed | Status |
|---|---|---|---|---|---|
| Heights | Terrain Tiles on AWS (Tilezen), mixed sources | each source's own (see Part 1) | yes | yes, per source | wording fixed 2026-12-08 |
| Land cover | ESA WorldCover 2021 v200 | CC BY 4.0 | yes | yes, exact line | wording fixed 2026-12-08 |
| Hawaii and Japan map colour | ESA WorldCover 2021 Sentinel-2 composite | CC BY 4.0 | yes | yes | wording fixed 2026-12-08 |
| Sand (Australia) | ASTER Geoscience Map of Australia, silica index (CSIRO, Geoscience Australia; read from Digital Earth Australia) | CC BY 4.0 | yes | yes | ok |
| Ecoregions | Resolve Ecoregions 2017 | CC BY 4.0 | yes | yes | ok |
| Rivers, lakes, places, regions | Natural Earth 10m | public domain | yes | no (given anyway) | ok |
| Towns | GeoNames via github.com/lutangar/cities.json | CC BY 4.0 | yes | yes | ok |
| Hand-placed names | written from general knowledge (facts, not copied maps) | ours | yes | no | ok |

The map credits are shown on the route planner (map.json "credits" plus names.json "credit"). They must also be
on a Credits screen and in CREDITS.txt, because the route planner is not the only place the data shows.

### Sound (rebuild/game/audio)

| File | Made from | Source | Licence | Status |
|---|---|---|---|---|
| engine_start, engine_idle, engine_load, engine_high .ogg | three recordings cut by tools/art_pipeline/engine_sounds_cut.py | Pixabay pages 376881 (engine roar), 366478 (muscle car drive-by), 297266 (car door shut), from Jim's Downloads folder | Pixabay Content License | allowed; save the three page links and the download dates here |

Pixabay's licence lets you use content in a sold game for free with no credit, as long as you do not sell or
give away the file on its own ("Standalone") and it is not used in a way that leans on a brand or a recognisable
person. Pixabay gives no warranty that an uploader really owned what they uploaded, so keep each page link and
download date. The sounds here are cut, looped and mixed, which is the kind of creative change the licence asks for.

### Pictures (rebuild/game/art, rebuild/game/icon.ico)

| What | Made by | Licence | Status |
|---|---|---|---|
| Plants, rocks, logs, termite mounds, ground, backdrop land | drawn by code (rebuild/artmaker, shaders) | ours | ok |
| Tyres and rims | drawn by code (make_wheel_art.py) | ours | ok |
| Stencils | drawn by code; digits drawn with DejaVu Sans Bold (free font licence, allows this) | ours | ok |
| Finish and bumps layers of parts | made by code from the paintings | ours | ok |
| Part paintings (engines, tanks, gearboxes, seat, lamps...) and the driver frames | carried over from the old game: Krea (AI) and Jim's own work | Krea's terms (paid plan) | ok: Jim confirmed 2026-12-08 he was on a paid Krea plan the whole time; declare as AI-made on Steam |
| Winch and light bar | drawn by code over the lamp painting | ours + the painting's | as above |
| Game icon | from the old game | unknown | CHECK the source |
| Driver model (art/driver_body: walker_*.png and the body pieces, from 2026-12-10 evening) | "Universal Base Characters" [Standard] by Quaternius, https://quaternius.itch.io/universal-base-characters (Superhero_Male_FullBody, Hair_Beard, Hair_Buzzed, Eyebrows_Regular), downloaded by Jim 2026-12-10; clothes painted on, hair greyed and posed by rebuild/artmaker/driver_body/ubc_dress.py and ubc_frames.py | CC0 1.0 (public domain) | ok: no credit needed, given anyway |
| Driver model before that (2026-12-10, replaced) | made by Muse (Jim's own helper) with local AI tools from a face Jim chose; no longer in the game | Jim's own (AI-made) | not shipped |
| Driver's moves | "Universal Animation Library" and "Universal Animation Library 2" [Standard] by Quaternius, https://quaternius.itch.io/universal-animation-library and https://quaternius.itch.io/universal-animation-library-2 (Idle_Loop, Walk_Loop, Jog_Fwd_Loop, Jump_Start, Jump_Land), downloaded by Jim 2026-12-10 | CC0 1.0 (public domain) | ok |
| Driver's body pieces before 2026-12-10 (art/driver_body) | rendered from "Man" by Quaternius (Ultimate Modular Men pack), https://poly.pizza/m/HMnuH5geEG, downloaded 2026-12-09; recoloured, reshaped (tank, collar, belt, boots added) and painted by rebuild/artmaker/driver_body | CC0 1.0 (public domain) | ok: no credit needed, given anyway |

### Fonts (rebuild/game/art/fonts)

| Font | Source | Licence | Status |
|---|---|---|---|
| Barlow Regular, Medium, SemiBold; Barlow Condensed SemiBold, Bold | Google Fonts repository (github.com/google/fonts, ofl/barlow and ofl/barlowcondensed), downloaded 2026-12-09 | SIL OFL 1.1, licence files shipped beside them | ok: may be bundled in a sold game; the fonts must not be sold on their own |
| Saira Stencil One | Google Fonts repository (ofl/sairastencilone), downloaded 2026-12-09 | SIL OFL 1.1, licence file shipped beside it | ok, as above |
| UI kit (panels, buttons, tabs, sliders, tick boxes in art/ui) | drawn by code (rebuild/artmaker/make_ui_kit.py) | ours | ok |

No brand names or logos are in the player-facing names or the pictures checked (the gearbox id "th400" is an
internal name the player never sees).

### Steam AI disclosure

Steam asks about AI-made content that players see or hear. Answer "pre-generated content: yes" and say, in
words like: "Some part pictures were first made with an AI image tool and then edited by hand.
The land, plants, rocks and wheels are drawn by the game's own code from real map data." Code written with AI
help does not need declaring.

### Research from Muse (muse-bridge/outbox)

Muse's notes are facts and numbers (sizes, places, costs, profiles) used to set the game's own data, and facts
are not owned by anyone. Nothing from those notes is copied into the game as a picture, sound or text. Its sound
research warns against BBC Sound Effects and any CC BY-NC sound: never put those in the game.

## Part 3: licence texts

### Godot Engine

Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.


Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

Godot also contains third-party libraries (FreeType, the engine's built-in fonts and others). Their full notices
are in the engine itself: Engine.get_copyright_info() and Engine.get_license_info() return them, so a Credits
screen can list them without copying them by hand.

### godot-cpp

Copyright (c) 2017-present Godot Engine contributors.


Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

### Box2D

Copyright (c) 2022 Erin Catto


Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

### Fonts: SIL Open Font License 1.1

Barlow and Barlow Condensed: Copyright 2017 The Barlow Project Authors (https://github.com/jpt/barlow).
Saira Stencil One: Copyright 2019 The Saira Stencil Project Authors (https://github.com/Omnibus-Type/Saira/SairaStencil).

-----------------------------------------------------------
SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
-----------------------------------------------------------

PREAMBLE
The goals of the Open Font License (OFL) are to stimulate worldwide
development of collaborative font projects, to support the font creation
efforts of academic and linguistic communities, and to provide a free and
open framework in which fonts may be shared and improved in partnership
with others.

The OFL allows the licensed fonts to be used, studied, modified and
redistributed freely as long as they are not sold by themselves. The
fonts, including any derivative works, can be bundled, embedded, 
redistributed and/or sold with any software provided that any reserved
names are not used by derivative works. The fonts and derivatives,
however, cannot be released under any other type of license. The
requirement for fonts to remain under this license does not apply
to any document created using the fonts or their derivatives.

DEFINITIONS
"Font Software" refers to the set of files released by the Copyright
Holder(s) under this license and clearly marked as such. This may
include source files, build scripts and documentation.

"Reserved Font Name" refers to any names specified as such after the
copyright statement(s).

"Original Version" refers to the collection of Font Software components as
distributed by the Copyright Holder(s).

"Modified Version" refers to any derivative made by adding to, deleting,
or substituting -- in part or in whole -- any of the components of the
Original Version, by changing formats or by porting the Font Software to a
new environment.

"Author" refers to any designer, engineer, programmer, technical
writer or other person who contributed to the Font Software.

PERMISSION & CONDITIONS
Permission is hereby granted, free of charge, to any person obtaining
a copy of the Font Software, to use, study, copy, merge, embed, modify,
redistribute, and sell modified and unmodified copies of the Font
Software, subject to the following conditions:

1) Neither the Font Software nor any of its individual components,
in Original or Modified Versions, may be sold by itself.

2) Original or Modified Versions of the Font Software may be bundled,
redistributed and/or sold with any software, provided that each copy
contains the above copyright notice and this license. These can be
included either as stand-alone text files, human-readable headers or
in the appropriate machine-readable metadata fields within text or
binary files as long as those fields can be easily viewed by the user.

3) No Modified Version of the Font Software may use the Reserved Font
Name(s) unless explicit written permission is granted by the corresponding
Copyright Holder. This restriction only applies to the primary font name as
presented to the users.

4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font
Software shall not be used to promote, endorse or advertise any
Modified Version, except to acknowledge the contribution(s) of the
Copyright Holder(s) and the Author(s) or with their explicit written
permission.

5) The Font Software, modified or unmodified, in part or in whole,
must be distributed entirely under this license, and must not be
distributed under any other license. The requirement for fonts to
remain under this license does not apply to any document created
using the Font Software.

TERMINATION
This license becomes null and void if any of the above conditions are
not met.

DISCLAIMER
THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT
OF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE
COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
INCLUDING ANY GENERAL, SPECIAL, INDIRECT, INCIDENTAL, OR CONSEQUENTIAL
DAMAGES, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF THE USE OR INABILITY TO USE THE FONT SOFTWARE OR FROM
OTHER DEALINGS IN THE FONT SOFTWARE.
