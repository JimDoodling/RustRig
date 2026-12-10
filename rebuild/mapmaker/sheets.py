"""A map cut into sheets, so the game can load only the ground near a route. Sheet (row 0, column 0) is the
north-west corner; every sheet is `size` pixels square but those of the last column and the last row, which
hold what is left over. A sheet is a PNG or a JPEG under the name <row>_<column>.sheet (a name the game
engine's importer leaves alone)."""
import os

import numpy as np
from PIL import Image

SAVE_AS = {"png": {"format": "PNG", "compress_level": 9}, "jpg": {"format": "JPEG", "quality": 90, "subsampling": 0}}


def write(folder: str, image: np.ndarray, size: int, kind: str) -> None:
    """Cut `image` into sheets in `folder`, which then holds nothing else. `kind` is "png" or "jpg"."""
    os.makedirs(folder, exist_ok=True)
    for old in os.listdir(folder):
        os.remove(os.path.join(folder, old))
    for row in range(0, image.shape[0], size):
        for column in range(0, image.shape[1], size):
            part = Image.fromarray(image[row:row + size, column:column + size])
            part.save(os.path.join(folder, f"{row // size}_{column // size}.sheet"), **SAVE_AS[kind])


def read(folder: str, size: int) -> np.ndarray:
    """The whole map `write` cut into the sheets in `folder`, put back together."""
    names = [name for name in os.listdir(folder) if name.endswith(".sheet")]
    rows = 1 + max(int(name.split("_")[0]) for name in names)
    columns = 1 + max(int(name.split("_")[1].split(".")[0]) for name in names)
    return np.concatenate([np.concatenate([np.asarray(Image.open(os.path.join(folder, f"{row}_{column}.sheet")))
                                           for column in range(columns)], axis=1) for row in range(rows)], axis=0)
