# Parallax backdrop pipeline

How IRONROAD's layered backdrops are made: far, mid and near layers, each a transparent strip that tiles sideways,
with see-through gaps in foliage and under arches. The first layered set was the user's ("redrock", from
`E:\AI Projects\Muse\backgrounds`). The first generated set is "pinewood".

## 1. Generate (Krea 2 Turbo, about 2 CU per layer)

Use one image per layer, all at `aspect_ratio 2.35:1`, `resolution 1K` (1568x672) and `creativity low`. Use the same
style words in every prompt so the layers match. Each layer goes on a perfectly flat solid magenta background
(#FF00FF). Green would key out the foliage.

Prompt pattern (swap the subject per land):

- **far**: `2D side-scrolling game background layer, far distance: a long panoramic silhouette of <distant
  mountains/hills>, soft <cool haze> tones with a warm dusk rim light, flat painterly style with soft cel shading,
  the whole band sits in the lower half, isolated on a perfectly flat solid magenta background (#FF00FF) everywhere
  else, no sky, no clouds, no ground, no text`
- **mid**: `... middle distance: a row of <trees / rock formations> and a natural rock arch, with clear see-through
  gaps between trunks, between branches and under the arch, painterly flat colours, <palette> and warm dusk light on
  the edges, standing along the bottom edge, isolated on a perfectly flat solid magenta background (#FF00FF) that
  shows through every gap between branches and under the arch, no sky, no ground plane, no text`
- **near**: `... near foreground: a low ridge of <boulders, shrubs, a fallen hollow log forming an arch with an open
  gap beneath it>, leafy ragged edges, painterly flat colours, <palette> with warm dusk rim light, the band hugs the
  bottom edge and is low, isolated on a perfectly flat solid magenta background (#FF00FF) above and in every gap, no
  sky, no text`

Download the result URLs with PowerShell `Invoke-WebRequest` (curl is blocked in the sandbox).

## 2. Cut: `python -I backdrop_cut.py <in.png> <out.png>`

1. **Key**: alpha comes from the distance to the key colour, sampled from the corners. Below 34 is cut, above 64
   is kept.
2. **Pockets**: leftover magenta-ish patches inside the shape are cut. This catches gaps the painter tinted
   instead of leaving clean.
3. **Choke and feather**: the cutout shrinks 2 px (the outer pixels carry the key colour) and the edge softens
   (blur 1.2).
4. **Edge colour**: within a few pixels of the edge, the colour comes from the clean paint just inside, bled
   outward. So there's no magenta fringe and no grey rim.
5. **Crop and tile**: crop to the alpha box. Blend the last 60 px into the first 60 px so the strip tiles.

## 3. Fix the far layer's tint: `python -I hue_shift.py far.png far.png -39 0.7`

The magenta background tints distant, hazy layers mauve. This takes them back to blue-violet.

## 4. Into the game

- Save the layers as `project/art/backdrop/<theme>_far.png`, `_mid.png` and `_near.png` (near is optional), then
  run `godot --headless --path project --import`.
- Add the theme to `SkyView.THEMES` under the biomes it suits.
- For sets made one layer per image (each layer fills its own frame), set the on-screen heights as shares of the
  screen in `SkyView.LAYER_H`. Pinewood uses far 0.30, mid 0.50, near 0.24. Sets painted as one stacked frame (like
  redrock) are listed in `SkyView.STACKED` and drawn at that frame's scale.
- The far layer carries on below its foot in its own bottom colour, so low gaps in the layers in front show distant
  country.
- Check it with `godot --path project --resolution 1600x900 -s tests/_redrock_shot.gd -- --theme=<theme> --out=<prefix>`.
  The test uses the `SkyView.theme_override` dev hook to show the theme.

## 4b. Seamless wrap: `python -I backdrop_wrap.py <in> <out> [--trim-left N] [--panels p2.png ...] [--levels 3] [--debug dbg.png]`

Every layer is tiled side by side, so its right end must run into its own left end with no visible join. This does
texture quilting (Efros-Freeman):
- it tries overlap widths (10-30% of the strip, at most 320 px) and keeps the one whose cheapest seam costs least;
- the seam is a minimum-error path cut down through the overlap (dynamic programming), so it follows sky gaps and
  valleys instead of slicing through a building;
- the two sides are blended along that cut by a Laplacian pyramid (Burt-Adelson) with matching context on both
  sides, so no box edge shows. `--levels` sets how far the blend reaches (2^levels px). Keep it at 3: a wide blend
  averages two different objects into a see-through ghost;
- `--panels` chains extra panels (Krea Turbo image-to-image variants of the same layer: the layer on #FF00FF in a
  1568x672 frame, strength 0.7, keyed with `backdrop_cut.py --keep`, scaled to the layer's content height) to make a
  longer loop. Only chain a panel whose style, palette and horizon height match: a clashing panel is a worse seam
  than a short repeat;
- it also inpaints magenta spill, fills small holes (`--fill-holes N`) and fills the foot below each column
  (`--open-foot` leaves see-through layers alone), keeping on-screen placement unchanged.
- `--trim-left 170` drops the old crossfade at the start of the v1 strips (backups in `art_source/backdrop_v1/`).
Check every join with `godot --path project --resolution 1600x900 -s tests/_wrap_shot.gd -- --out=<dir>`: each
layer's join sits at the screen's centre under a red tick. `tests/_world_shot.gd` shows the game itself.

## 5. Foreground and sprite sheets (single elements: trees, clumps, vines)

Ask for an asset sheet: N separate elements with wide empty gaps between them, on flat magenta. Then:

1. `python -I backdrop_cut.py sheet.png keyed.png --keep`: key and clean only, with no crop and no tiling.
2. `python -I sheet_split.py keyed.png <out_dir> <prefix> [merge_px] [min_area] [--columns]`: one PNG per element.
   Without `--columns` it separates by connected shapes, merging pieces closer than merge_px. Use `--columns` for
   things standing in a row whose roots or leaves touch: the sheet is cut at the emptiest columns between them.
3. `python -I piece_clean.py <pieces...>`: keep each piece's main shape, which drops a neighbour's sliver, and
   feather the side edges, so a column cut never shows as a hard vertical line.

In game (`scripts/foreground.gd`, art in `project/art/world/fg/`):
- `fgtree_*` are roadside trees standing in the world (never in screen space: they move exactly with the road).
  One row is on the far verge, drawn behind the rig. The other is on the near verge, in shade, drawn over the rig
  and faded where it would hide it.
- Atmospherics are drawn on a plane just in front of the road, pinned to world spots: dust, ash, seed fluff, snow,
  fireflies, drifting leaves, soft light shafts and ground mist. The heat haze over hot country is a screen shader
  in SkyView.
- `fgclump_*` are grass, reeds and ferns along the ground line, drawn in the world in front of the rig.

## People: walk cycles over a pose guide

Image models redraw the same stride when asked for a walk cycle in words. Give them the poses instead:

1. Pose guide: `Walk-Cycle.gif` from Wikimedia Commons (a gray 3D mannequin, 10 frames of a real walk; CC BY 3.0,
   https://commons.wikimedia.org/wiki/File:Walk-Cycle.gif, credit it in the game's credits). Frames are keyed off white
   and laid 5 x 2 on magenta (2520 x 1080).
2. Upload it (Krea presigned upload; use Windows' own `curl.exe`, Git Bash's curl fails on the certificate).
3. `bfl/flux-2-klein` 1K 16:9 (about 4 CU; lay the guide out 1920 x 1080) with the pose guide as `image_urls`. It holds the poses and the outfit well. (nano-banana-2 also works but is about 59-89 CU: ask first.) Prompt: "repaint every mannequin as the SAME character
   ... keep each figure's exact pose, which foot is forward, size and grid position; flat magenta background".
4. Key and split by grid cell (`sheet_split.py --columns` per row), feet aligned to the cell's ground line.
`mannequin.py` (drawn stick poses) and `pose_from_photos.py` (Muybridge silhouettes) were tried first and are weaker
guides.

## 4c. Compositing in the game (`shaders/backdrop_layer.gdshader`, `shaders/backdrop_group.gdshader`)

SkyView draws each painted layer as one screen-wide rect through `backdrop_layer`, and each theme's layers sit in a
`CanvasGroup` with `backdrop_group` (a Photoshop layer group with a mask). Knobs are constants in `sky_view.gd`:
- **Feathered masks:** a theme change sweeps the new set in from the right over the whole group, inside a soft band
  (`WIPE_FEATHER`, 0.2 of the screen each side). The old group gets exactly 1 minus that mask, so nothing shows
  through. The silhouette's top fades into the sky haze (`TOP_FEATHER` per layer: [px, amount]).
- **Frequency-separation healing:** within `HEAL_PX` of each strip's wrap column, a wide horizontal low-pass that runs
  across the wrap replaces the local low frequency. The grain stays as painted.
- **Atmosphere and grade:** mix(colour, horizon haze, depth). Depth is `LAYER_HAZE` × 0.8, deeper towards the layer's
  top. Then the sky gradient goes on in Soft Light at `GRADE` (0.22).
- **Noise-eroded edges:** the wipe's edge, the top fade and the strip-to-fill join wobble with 4-octave value noise
  (`NOISE_AMP` 0.15). Use the sin-free hash: `sin()`-based hashes go blocky on the GPU.
- The frontmost layer carries its ground colour on down below its foot, so a dip in the road shows land.
- Check a theme change half-way with `godot --path project --resolution 1600x900 -s tests/_wipe_shot.gd -- --out=<dir>`.

## 6. Spliced art: heal every join (`splice_heal.py`)

Whenever a piece of art is put together from parts of a painting, every join gets the backdrop healing. Parts
include a nine-slice frame, a sheet stitched from crops, or a chain of panels. The healing:
- splice through an overlap along a min-cost cut, with a Laplacian blend (as in 4b);
- then a frequency-separation heal at the join: wide low-pass tone, painted grain kept.

Never paste crops edge to edge.
- `python -I splice_heal.py nine <keyed.png> <out.png> --box L,T,R,B --margin M --edge-x X0,X1 --edge-y Y0,Y1 --scale 0.5`
  builds a nine-slice frame. The HUD plate `project/art/ui/plate9.png` was made this way from a Krea Turbo panel
  painting: box 69,50,1308,719, margin 130, edge-x 520,860, edge-y 280,500, scale 0.5.
- `python -I splice_heal.py heal <in> <out> --x ... --y ...` heals art that is already spliced at known columns and
  rows.
- For code that splices in Python, call `splice_h`, `splice_v` and `heal` directly.
