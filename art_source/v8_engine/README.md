# Rusty big-block V8 (Blender, built from numbers)

- `parts.json`: every size and position, from published big-block figures (metres).
- `build_v8.py`: builds the engine section by section from parts.json and renders it with Cycles.
  `python build_v8.py parts.json <out_dir> --view side|hero --samples 128 --size 1024 [--save]`
  (runs with Blender's own Python, or `pip install bpy` in a Python 3.13 venv).
- `sprite.py <render> <out> <px>`: crop and shrink to a part sprite. `tone.py <in> <out>`: desaturate, darken, 1px outline.
- Used for `project/art/parts/eng_bbv8_74.png` (side, 128 px) and `pp_bigblock.png` (side, 192 px).
